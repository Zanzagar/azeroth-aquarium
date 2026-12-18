-- Summarise a client capture: lua tools/capture-report.lua fixtures/captures/<file>.lua  (from the repo root)
-- The SavedVariables file is loaded as DATA in an empty environment (no functions reachable).
-- As a library (tests): local Report = loadfile("tools/capture-report.lua")(); Report.lines(db) -> { line, ... }
--
-- It prints the self-test, modules, errors and bench results (with the screenshot times), every loot
-- window's event sequence with the catch pipeline's verdicts scored against the raw events, a tally for
-- each open question, the catch records and the last events of the general ring, then the AFK records.
local Report = {}

local function s(v) return tostring(v) end
local function list(t) return type(t) == "table" and t or {} end
local function num(v) return type(v) == "number" and v or nil end

local function positiveInteger(n)
  return num(n) and n > 0 and n < 2 ^ 53 and n == math.floor(n)
end

-- Signed offset in seconds, to the millisecond.
local function off(t, t0)
  if not num(t) or not num(t0) then return "?" end
  return ("%+.3f"):format(t - t0)
end

function Report.load(path)
  local chunk = assert(loadfile(path))
  local env = {}
  setfenv(chunk, env)
  chunk()
  return env.AzerothAquariumDB or {}
end

-- The Fishing spell IDs the addon knows (AzerothAquarium/Data/FishingSpells.lua, loaded as data).
local function fishingSpells()
  local chunk = loadfile("AzerothAquarium/Data/FishingSpells.lua")
  local ns = {}
  if chunk then
    setfenv(chunk, {})
    pcall(chunk, "AzerothAquarium", ns)
  end
  return type(ns.FISHING_SPELLS) == "table" and ns.FISHING_SPELLS or {}
end

-- Header, client, modules, errors, self-test, bench ---------------------------------------------

local function header(out, db, cap, meta, indices)
  out[#out + 1] = ("schema %s, sessions %s, events %d, catches %d, windows %d, errors %d"):format(s(db.schema),
    s(cap.sessions), #indices.events, #indices.catches, #indices.windows, #indices.errors)
  local b = meta.build
  if type(b) == "table" then out[#out + 1] = ("client %s build %s toc %s"):format(s(b.version), s(b.build), s(b.toc)) end
  local f = meta.fishingSkill
  if type(f) == "table" then
    out[#out + 1] = ("fishing skill %s/%s (+%s) skillLine %s"):format(s(f.rank), s(f.max), s(f.modifier), s(f.skillLine))
  end
  local missing = {}
  for k, v in pairs(list(cap.apiPresence)) do if v ~= "function" then missing[#missing + 1] = k .. "=" .. s(v) end end
  table.sort(missing)
  out[#out + 1] = "APIs not functions: " .. (#missing > 0 and table.concat(missing, ", ") or "none")
  local w = {}
  for k, v in pairs(list(meta.widgets)) do w[#w + 1] = k .. "=" .. s(v) end
  table.sort(w)
  out[#out + 1] = "widgets: " .. table.concat(w, " ")
  local reg = {}
  for k, v in pairs(list(meta.registeredEvents)) do if not v then reg[#reg + 1] = k end end
  table.sort(reg)
  out[#out + 1] = "events that failed to register: " .. (#reg > 0 and table.concat(reg, ", ") or "none")
  local dropped = {}
  for k, v in pairs(list(meta.ringDropped)) do dropped[#dropped + 1] = k .. " x" .. s(v) end
  table.sort(dropped)
  if #dropped > 0 then out[#out + 1] = "ring dropped outside fishing: " .. table.concat(dropped, ", ") end
end

-- "name=status ...": the names in `first` in that order (Main.lua's boot steps run in this order), then
-- the rest sorted.
local function statusLine(t, first)
  local parts, done = {}, {}
  for _, k in ipairs(first or {}) do
    if list(t)[k] ~= nil then
      parts[#parts + 1] = k .. "=" .. s(t[k])
      done[k] = true
    end
  end
  local rest = {}
  for k, v in pairs(list(t)) do
    if not done[k] then rest[#rest + 1] = s(k) .. "=" .. s(v) end
  end
  table.sort(rest)
  for _, p in ipairs(rest) do parts[#parts + 1] = p end
  return table.concat(parts, " ")
end

local function modules(out, meta)
  local m = meta.modules
  if type(m) ~= "table" then
    out[#out + 1] = "modules: none recorded"
    return
  end
  out[#out + 1] = "modules: boot " .. statusLine(m.boot, { "savedData", "probe", "tank" })
  out[#out + 1] = "  OnAddonLoaded " .. statusLine(m.OnAddonLoaded)
  out[#out + 1] = "  OnLogin " .. statusLine(m.OnLogin)
  out[#out + 1] = "  loaded " .. table.concat(list(m.loaded), " ")
end

local function errors(out, cap, indices, damaged)
  out[#out + 1] = ("errors: %d distinct"):format(#indices)
  if damaged then out[#out + 1] = "  (damaged error list)" end
  for _, i in ipairs(indices) do
    local x = cap.errors[i]
    if type(x) == "table" then
      out[#out + 1] = ("  %sx %s: %s (first %s, last %s)"):format(s(x.n), s(x.where), s(x.msg), s(x.first), s(x.last))
    else
      out[#out + 1] = ("%3d (damaged error)"):format(i)
    end
  end
end

local function selftest(out, meta)
  local r = meta.selftest
  if type(r) ~= "table" then
    out[#out + 1] = "self-test: none recorded"
    return
  end
  local skipped = type(r.skipped) == "table" and #r.skipped > 0 and (", skipped " .. table.concat(r.skipped, " ")) or ""
  out[#out + 1] = ("self-test (%s, %s): %s/%s passed%s%s, %s, at %s"):format(s(r.trigger), s(r.mode), s(r.passed),
    s((num(r.passed) or 0) + (num(r.failed) or 0)), num(r.ms) and (" in %.1f ms"):format(r.ms) or "", skipped, s(r.lua), s(r.at))
  for _, c in ipairs(list(r.checks)) do
    if not c.ok then
      out[#out + 1] = ("  FAILED %s: got %s want %s%s"):format(s(c.name), s(c.got), s(c.want),
        c.err and (" error " .. s(c.err)) or "")
    end
  end
end

local function bench(out, meta)
  local b = meta.bench
  if type(b) ~= "table" then
    out[#out + 1] = "bench: none recorded"
    return
  end
  local parts = {}
  for _, st in ipairs(list(b.stages)) do
    parts[#parts + 1] = ("%s%s=%s(min %s, loaded %s)"):format(s(st.kind), s(st.n),
      num(st.fpsAvg) and ("%.0f"):format(st.fpsAvg) or "?", num(st.fpsMin) and ("%.0f"):format(st.fpsMin) or "?", s(st.loaded))
  end
  out[#out + 1] = ("bench display %s: %s"):format(s(b.display), table.concat(parts, " "))
  for _, sc in ipairs(list(b.screens)) do
    out[#out + 1] = ("  screenshot %s server %s local %s: %s/%s loaded after %s s, %s"):format(s(sc.stage), s(sc.at),
      s(sc.date), s(sc.loaded), s(sc.n), s(sc.waited), s(sc.result))
  end
end

-- Windows ----------------------------------------------------------------------------------------

-- Read the ID field of the link itself. An embedded "item:" is not
-- enough, and currency links stay non-items even if the type is hidden.
-- Return the item ID, damage flag, link kind and currency ID, if any.
local function linkedItem(sl)
  local link = sl.link
  if link == nil or link == "<secret>" then return nil end
  if type(link) ~= "string" then return nil, true end
  local payload = link
  local start = link:find("|H", 1, true)
  if start then
    if link:find("|H", start + 2, true) then return nil, true end
    payload = link:match("^|H([^|]*)|h", start)
    -- Capture:Sanitize truncates long link strings after 300 bytes.
    if not payload and #link == 303 and link:sub(-3) == "..." then payload = link:sub(start + 2, -4) end
    if not payload then return nil, true end
  end
  if sl.slotType == 0 and payload:match("^item::") then return nil end
  local kind, field = payload:match("^(%a+):([^:]*)")
  if kind ~= "item" and kind ~= "currency" then return nil, true end
  if not field:match("^%d+$") then return nil, true end
  local id = tonumber(field)
  if kind == "currency" then return nil, not positiveInteger(id), kind, id end
  return id, false, kind
end

-- GetLootSlotInfo and GetLootSlotLink can identify the same currency
-- independently. A secret or missing ID cannot contradict the link.
local function currencyMismatch(sl, currency)
  return currency and positiveInteger(sl.currencyID) and sl.currencyID ~= currency
end

local function slotText(sl)
  local id = sl.itemID
  local linked, invalid, _, currency = linkedItem(sl)
  if sl.link == "<secret>" then
    id = id == nil and "<secret>" or s(id) .. " (link <secret>)"
  elseif sl.link == nil and id ~= nil then
    id = s(id) .. " (missing link)"
  elseif invalid then
    id = s(id) .. " (invalid item link)"
  elseif currencyMismatch(sl, currency) then
    local item = id ~= nil and s(id) .. ", " or ""
    id = item .. "currency " .. s(sl.currencyID) .. " (currency link " .. s(currency) .. ")"
  elseif currency and id ~= nil then
    id = s(id) .. " (currency link " .. s(currency) .. ")"
  elseif linked and linked ~= id then
    id = s(id) .. " (link " .. s(linked) .. ")"
  end
  return ("%sx%s %s:%s%s"):format(s(id), s(sl.qty), s(sl.srcKind), s(sl.srcId), sl.srcTag and (" #" .. s(sl.srcTag)) or "")
end

local function eventText(e)
  local name = type(e.e) == "string" and e.e ~= "" and e.e or "UNKNOWN"
  if name == "LOOT_READY" or name == "LOOT_OPENED" or (name == "UNKNOWN" and e.slots) then
    local slots = {}
    for _, sl in ipairs(list(e.slots)) do slots[#slots + 1] = slotText(sl) end
    return ("%s auto=%s fishing=%s n=%s [%s]"):format(name, s(e.autoLoot), s(e.isFishing), s(e.n), table.concat(slots, ", "))
  elseif name == "LOOT_CLOSED" then
    return ("%s n=%s fishing=%s"):format(name, s(e.n), s(e.isFishing))
  elseif name == "LOOT_SLOT_CLEARED" then
    return ("%s slot=%s"):format(name, s(e.slot))
  elseif name == "CHAT_MSG_LOOT" then
    if e.mine then return ("%s mine %sx%s"):format(name, s(e.itemID), s(e.count)) end
    return name .. " (another player)"
  elseif name:sub(1, 15) == "UNIT_SPELLCAST_" then
    return ("%s %s %s"):format(name, s(e.spellID), s(e.name))
  elseif name == "UI_ERROR_MESSAGE" then
    return ("%s %s %q"):format(name, s(e.errorType), s(e.message))
  end
  local fields = {}
  for k, v in pairs(e) do
    if k ~= "t" and k ~= "e" and type(v) ~= "table" then fields[#fields + 1] = k .. "=" .. s(v) end
  end
  table.sort(fields)
  return name .. (#fields > 0 and (" " .. table.concat(fields, " ")) or "")
end

-- Adapters/Catch.lua's SAME_WINDOW_SECONDS: a read more than this many seconds after the first read of Catch's window
-- starts a new Catch window, even inside one of the probe's records (no LOOT_CLOSED or cast between them).
Report.SAME_WINDOW_SECONDS = 2
-- Adapters/Catch.lua's CAST_SECONDS: loot whose every item source is a GameObject, within this many seconds of a Fishing
-- cast no window has used yet, makes Catch's window a fishing window though IsFishingLoot reads false (inferred).
Report.CAST_SECONDS = 30
function Report.timingBudget(events) return math.max(4096, 2 * events) end
Report.START_LIMIT = 4096 -- revisits while finding common channel starts across one report
Report.REQUEST_LIMIT = 1024 -- search steps shared by all candidate histories of one window

-- The raw facts of one window: was it fishing loot, what did it list, what did the pipeline judge.
local function facts(w)
  local f = { fishing = false, listed = {}, firstReadyFishing = nil, zeroBeforeRepeat = false, closesRead = {},
    objectSources = 0, otherSources = 0 }
  local reads = 0
  for _, e in ipairs(list(w.ev)) do
    if e.e == "LOOT_READY" or e.e == "LOOT_OPENED" then
      reads = reads + 1
      if e.isFishing == true then f.fishing = true end
      if e.e == "LOOT_READY" and f.firstReadyFishing == nil then f.firstReadyFishing = e.isFishing == true end
      if e.e == "LOOT_READY" then
        if f.zeroSeen then f.zeroBeforeRepeat = true end -- a READY after one that listed nothing
        if num(e.n) == 0 then f.zeroSeen = true end
      end
      for _, sl in ipairs(list(e.slots)) do
        -- Every source the slot merges (srcKinds), else its first (srcKind).
        for _, kind in ipairs(type(sl.srcKinds) == "table" and sl.srcKinds or { sl.srcKind }) do
          if kind == "GameObject" then f.objectSources = f.objectSources + 1 else f.otherSources = f.otherSources + 1 end
        end
      end
    elseif e.e == "LOOT_CLOSED" then
      if e.isFishing == true then f.fishing = true end
      f.closesRead[#f.closesRead + 1] = e.n
    end
  end
  f.confirmed, f.unconfirmed = {}, {}
  for _, v in ipairs(list(w.verdicts)) do
    local into = v.confirmed and f.confirmed or f.unconfirmed
    if v.itemID ~= nil then into[v.itemID] = (into[v.itemID] or 0) + (num(v.qty) or 1) end
  end
  return f
end

local function counts(t)
  local keys = {}
  for k in pairs(t) do keys[#keys + 1] = k end
  table.sort(keys, function(a, b) return s(a) < s(b) end)
  local parts = {}
  for _, k in ipairs(keys) do parts[#parts + 1] = s(k) .. "x" .. s(t[k]) end
  return #parts > 0 and table.concat(parts, " ") or "none"
end

-- A window the catch pipeline should judge: IsFishingLoot() read true at some point, or Catch's inferred
-- rule holds (every source of every slot a GameObject, after a Fishing cast at most 30 s before it that
-- no earlier window used: Catch lets one cast vouch for one window).
local function isCandidate(w, f, spells, used)
  if f.fishing then return true end
  local c = w.cast
  if f.objectSources == 0 or f.otherSources > 0 or type(c) ~= "table" or not num(c.t) or not num(w.t0) then return false end
  if used[f.castKey] then return false end
  return w.t0 - c.t <= 30 and (spells[c.spell] == true or c.name == "Fishing")
end

-- GetTime restarts with the client, so window times compare only within one session ("<session>.<n>").
local function session(w) return s(w.id):match("^([^%.]+)%.") or "?" end
local function receiptKey(w, itemID, t) return session(w) .. "|" .. s(t) .. "|" .. s(itemID) end

-- The loot sources a read's item slots name (Catch reads only item slots: Adapters/Catch.lua ReadSlots), each as the
-- kind, ID and spawn tag Capture/Probe.lua keeps of its GUID; nil when they name none. The second value says whether
-- every one is a GameObject (Catch's Inferable).
local function itemSources(e)
  local set, objects = nil, true
  for _, sl in ipairs(list(e.slots)) do
    if sl.itemID ~= nil then
      local merged = type(sl.srcKinds) == "table" and type(sl.srcIds) == "table" and type(sl.srcTags) == "table"
      for k = 1, merged and #sl.srcKinds or 1 do
        local kind, id, tag = sl.srcKind, sl.srcId, sl.srcTag
        if merged then kind, id, tag = sl.srcKinds[k], sl.srcIds[k], sl.srcTags[k] end
        if type(kind) == "string" and kind ~= "<secret>" then
          set = set or {}
          set[kind .. ":" .. s(id) .. ":" .. s(tag)] = true
          objects = objects and kind == "GameObject"
        end
      end
    end
  end
  return set, set ~= nil and objects
end

-- Catch's windows over each session's reads in order, across the probe's records (Adapters/Catch.lua WindowFor: a read
-- joins the current window within SAME_WINDOW_SECONDS of its first read if their item sources overlap or, where either
-- names none, if that window was fishing or is still open; a LOOT_CLOSED ends it, and so does the read that starts the
-- next one). Each slot index is one unit of its window, as Catch (AddPending) and Capture/Probe.lua (List) count
-- them: the item the first read lists there, at the most any read shows of it, listed by the record holding that read.
-- all[i].listed counts a record's units by item: those of its first window with loot, and of a later one only if that is
-- fishing. A window is fishing once IsFishingLoot vouches for one of its reads, or Catch infers it from a Fishing cast
-- (`spells`, or the name; any other cast ends that) within CAST_SECONDS that no fishing window has listed units since
-- (Catch's OnLoot: one cast, one window). A read joined to a fishing window that neither IsFishingLoot nor one of the
-- window's sources vouches for lists nothing: Catch's OnLoot ignores it.
-- all[i].windows: the windows of the counted units, each with endAt where the capture shows when it ended and recs,
-- the records holding its reads.
local function catchWindows(ws, all, spells)
  local cw, sess, cast, sentAt
  local function sent(spell, name, t)
    if not num(t) or sentAt[t] then return end
    sentAt[t] = true
    cast = (spells[spell] == true or name == "Fishing") and t or nil
  end
  for i, w in ipairs(ws) do
    if session(w) ~= sess then sess, cw, cast, sentAt = session(w), nil, nil, {} end
    local units = {}
    all[i].units = units
    if type(w.cast) == "table" then sent(w.cast.spell, w.cast.name, w.cast.t) end -- the cast before the record
    for _, e in ipairs(list(w.ev)) do
      if e.e == "UNIT_SPELLCAST_SENT" then
        sent(e.spellID, e.name, e.t)
      elseif e.e == "LOOT_CLOSED" then
        if cw and not cw.ended then cw.ended, cw.endAt = true, num(e.t) end
      elseif e.e == "LOOT_READY" or e.e == "LOOT_OPENED" then
        local t, srcs, objects = num(e.t), itemSources(e)
        local joined = false
        if cw and t and num(cw.at) and t - cw.at <= Report.SAME_WINDOW_SECONDS then
          if srcs and next(cw.sources) ~= nil then
            for k in pairs(srcs) do joined = joined or cw.sources[k] == true end
          else
            joined = cw.fishing or not cw.ended
          end
        end
        if not joined then
          if cw and not cw.ended then cw.ended, cw.endAt = true, t end
          cw = { at = t, sources = {}, slots = {}, fishing = false, ended = false, recs = {} }
        end
        cw.recs[i] = true
        -- Catch's OnLoot ignores a read joined to a fishing window that neither IsFishingLoot nor the window's own loot
        -- source vouches for: it lists no unit there, takes none of its sources and leaves the cast unspent.
        local vouched = not cw.fishing or e.isFishing == true
        for k in pairs(srcs or {}) do vouched = vouched or cw.sources[k] == true end
        if e.isFishing == true or (objects and cast and t and t - cast <= Report.CAST_SECONDS) then cw.fishing = true end
        if vouched then
          for k in pairs(srcs or {}) do cw.sources[k] = true end
        end
        local added = false
        for idx, sl in ipairs(vouched and list(e.slots) or {}) do
          local u = cw.slots[idx]
          if sl.itemID ~= nil and u == nil then
            u = { id = sl.itemID, qty = num(sl.qty) or 1, win = cw }
            cw.slots[idx], units[#units + 1], added = u, u, true
          elseif sl.itemID ~= nil and u.id == sl.itemID then
            u.qty = math.max(u.qty, num(sl.qty) or 1)
          end
        end
        if added and cw.fishing then cast = nil end -- one cast, one window (Catch's OnLoot)
      end
    end
  end
  for _, f in ipairs(all) do
    local counted, any = {}, false
    f.listed, f.windows = {}, {}
    for _, u in ipairs(f.units) do
      if counted[u.win] == nil then
        counted[u.win] = u.win.fishing or not any
        any = true
        if counted[u.win] then f.windows[#f.windows + 1] = u.win end
      end
      if counted[u.win] then f.listed[u.id] = (f.listed[u.id] or 0) + u.qty end
    end
  end
end

-- Which window each receipt belongs to. A receipt can sit in several windows' lists (each keeps the ones
-- in its own receipt period). One that a confirmation used (same session, time and item: Catch confirms
-- inside the receipt's own event) is that window's; an unused one is a window's only when no other
-- window that lists its item holds it too. Ambiguous ones are scored for no window.
local function ownReceipts(ws, all)
  local usedBy, holders = {}, {}
  for i, w in ipairs(ws) do
    for _, v in ipairs(list(w.verdicts)) do
      local key = receiptKey(w, v.itemID, v.t)
      if v.confirmed and usedBy[key] == nil then usedBy[key] = i end
    end
    for _, r in ipairs(list(w.receipts)) do
      if all[i].listed[r.itemID] then
        local key = receiptKey(w, r.itemID, r.t)
        holders[key] = (holders[key] or 0) + 1
      end
    end
  end
  for i, w in ipairs(ws) do
    local own, ambiguous = {}, {}
    all[i].ownKeys = {}
    for _, r in ipairs(list(w.receipts)) do
      if r.itemID ~= nil then
        local key, n = receiptKey(w, r.itemID, r.t), num(r.count) or 1
        local by = usedBy[key]
        if by == i or (by == nil and (holders[key] or 0) <= 1) then
          own[r.itemID] = (own[r.itemID] or 0) + n
          all[i].ownKeys[key] = true
        elseif by == nil then
          ambiguous[r.itemID] = (ambiguous[r.itemID] or 0) + n
        end
      end
    end
    all[i].own, all[i].ambiguous = own, ambiguous
  end
end

-- GetTime readings of one event by two frames may differ by a tick (Capture/Probe.lua's READ_SLACK).
local TICK = 0.0015

-- How many of each window's confirmations no receipt backs (all[i].unbacked). A receipt backs at most its count,
-- however many windows' lists hold it. A confirmation draws only on the receipts its own Catch window's records hold:
-- the record's own list and those of the other records its Catch windows span (catchWindows: a money-only mob window's
-- record holds a receipt that the bobber's read, in the next record, claims), since every record whose receipt period
-- covers a receipt holds it. Catch confirms inside the receipt's own event (same session, time and item: matched first),
-- or claims a receipt it held at the later read that lists the unit: an earlier receipt of that item, still unspent.
local function backReceipts(ws, all)
  local left, holds, spans = {}, {}, {}
  for i, w in ipairs(ws) do
    local here = {} -- two receipts of one item in one frame share a key: each window covering them holds both
    for _, r in ipairs(list(w.receipts)) do
      if r.itemID ~= nil then
        local key = receiptKey(w, r.itemID, r.t)
        here[key] = (here[key] or 0) + (num(r.count) or 1)
      end
    end
    for key, n in pairs(here) do left[key] = math.max(left[key] or 0, n) end
    holds[i], spans[i] = here, { [i] = true }
    for _, win in ipairs(all[i].windows) do
      for j in pairs(win.recs) do spans[i][j] = true end
    end
  end
  local owed = {}
  for i, w in ipairs(ws) do
    owed[i] = {}
    for _, v in ipairs(list(w.verdicts)) do
      if v.confirmed and v.itemID ~= nil then
        local key, n = receiptKey(w, v.itemID, v.t), num(v.qty) or 1
        local held = false
        for j in pairs(spans[i]) do held = held or holds[j][key] ~= nil end
        local take = held and math.min(n, left[key] or 0) or 0
        if take > 0 then left[key] = left[key] - take end
        if n > take then owed[i][#owed[i] + 1] = { v = v, n = n - take } end
      end
    end
  end
  for i, w in ipairs(ws) do
    local unbacked = {}
    local receipts = {}
    for j = 1, #ws do
      if spans[i][j] then
        for _, r in ipairs(list(ws[j].receipts)) do receipts[#receipts + 1] = r end
      end
    end
    for _, o in ipairs(owed[i]) do
      for _, r in ipairs(receipts) do
        local key = receiptKey(w, r.itemID, r.t)
        if o.n > 0 and r.itemID == o.v.itemID and (left[key] or 0) > 0 and num(r.t) and num(o.v.t) and r.t <= o.v.t + TICK then
          local take = math.min(o.n, left[key])
          left[key], o.n = left[key] - take, o.n - take
        end
      end
      if o.n > 0 then unbacked[o.v.itemID] = (unbacked[o.v.itemID] or 0) + o.n end
    end
    all[i].unbacked = unbacked
  end
end

-- Catch reports a unit unconfirmed CONFIRM_SECONDS after its window ends (Adapters/Catch.lua), on a timer that runs
-- 0.05 s later (StartClocks), on the client's next frame: SWEEP_SLACK covers both.
Report.CONFIRM_SECONDS = 3
Report.SWEEP_SLACK = 0.5
-- Capture/Probe.lua ends a record at its first event WINDOW_TAIL seconds after its last LOOT_CLOSED ("tail"), or
-- WINDOW_TIMEOUT seconds after its last read ("timeout"): its session went on at least that long.
Report.WINDOW_TAIL, Report.WINDOW_TIMEOUT = 5, 120
Report.RECEIPT_TAIL = 5 -- Probe:Receipt keeps recording until this long after EndWindow

-- The latest GetTime a record shows its session reached: its own events, receipts and verdicts, and the time its tail
-- or timeout took when the probe ended it so.
local function reached(w)
  local t, lastRead, lastClose = num(w.t0) or -math.huge, nil, nil
  for _, field in ipairs({ "ev", "receipts", "verdicts" }) do
    for _, x in ipairs(list(w[field])) do
      if num(x.t) and x.t > t then t = x.t end
    end
  end
  for _, e in ipairs(list(w.ev)) do
    if num(e.t) and (e.e == "LOOT_READY" or e.e == "LOOT_OPENED") then lastRead = e.t end
    if num(e.t) and e.e == "LOOT_CLOSED" then lastClose = e.t end
  end
  if w.ended == "tail" and lastClose then t = math.max(t, lastClose + Report.WINDOW_TAIL) end
  if w.ended == "timeout" and lastRead then t = math.max(t, lastRead + Report.WINDOW_TIMEOUT) end
  return t
end

-- Which records are past Catch's deadline, so that every unit they list has had its verdict (all[i].settled): every
-- Catch window holding one of their counted units ended where the capture shows it (catchWindows: at a LOOT_CLOSED, or
-- at the read that started the next window), and the record or a later one of its session reached a time
-- CONFIRM_SECONDS and SWEEP_SLACK after the last of those ends. The probe's tail runs from the record's last LOOT_CLOSED
-- and its timeout proves nothing (Catch keeps a window open while the client shows its loot), so neither ends a
-- window. Another session's records never count: GetTime restarts with the client.
local function settle(ws, all)
  local latest = -math.huge -- over the record and the later records of its session
  for i = #ws, 1, -1 do
    local w, nextW = ws[i], ws[i + 1]
    if not (nextW ~= nil and session(nextW) == session(w)) then latest = -math.huge end
    latest = math.max(latest, reached(w))
    local ended = #all[i].windows > 0 and -math.huge or nil
    for _, win in ipairs(all[i].windows) do
      ended = (ended and num(win.endAt)) and math.max(ended, win.endAt) or nil
    end
    all[i].settled = ended ~= nil and latest >= ended + Report.CONFIRM_SECONDS + Report.SWEEP_SLACK
  end
end

-- The pipeline's verdicts against the raw events: a list of problems (empty when it did right).
local function score(w, f, spells, used)
  local problems = {}
  local judged = next(f.confirmed) ~= nil or next(f.unconfirmed) ~= nil
  local candidate = isCandidate(w, f, spells, used)
  if candidate and next(f.listed) ~= nil and f.castKey then used[f.castKey] = true end
  if candidate then
    for id, q in pairs(f.listed) do
      local expect, got = math.min(q, f.own[id] or 0), f.confirmed[id] or 0
      if expect > 0 and got == 0 then
        problems[#problems + 1] = ("MISSED %s (received, never confirmed)"):format(s(id))
      elseif got < expect then
        problems[#problems + 1] = ("SHORT %s (received %s, confirmed %s)"):format(s(id), s(expect), s(got))
      end
    end
    if next(f.listed) ~= nil and not judged then
      problems[#problems + 1] = "UNJUDGED (fishing loot, no verdict)"
    elseif f.settled then -- every unit listed has had its verdict: confirmed and unconfirmed make up its quantity
      for id, q in pairs(f.listed) do
        local n = (f.confirmed[id] or 0) + (f.unconfirmed[id] or 0)
        if n < q then problems[#problems + 1] = ("UNJUDGED %s (listed %s, judged %s)"):format(s(id), s(q), s(n)) end
      end
    end
  else
    f.notFishing = true
    if judged then
      local cast = w.cast
      problems[#problems + 1] = ("JUDGED NON-FISHING? (IsFishingLoot never true; cast %s)"):format(type(cast) == "table" and s(cast.name) or "none")
    end
  end
  for id, c in pairs(f.confirmed) do
    local unbacked = f.unbacked[id] or 0
    if unbacked > 0 then
      problems[#problems + 1] = ("UNBACKED %s (confirmed x%s, receipts back x%s)"):format(s(id), s(c), s(c - unbacked))
    end
    if c > (f.listed[id] or 0) then
      problems[#problems + 1] = ("OVER %s (confirmed %s, listed %s)"):format(s(id), s(c), s(f.listed[id] or 0))
    end
  end
  table.sort(problems)
  return problems
end

local function castText(c, t0)
  local parts = { ("cast: SENT %s %s %s"):format(s(c.spell), s(c.name), off(c.t, t0)) }
  if type(c.start) == "table" then parts[#parts + 1] = ("CHANNEL_START %s %s"):format(s(c.start.spell), off(c.start.t, t0)) end
  if type(c.stop) == "table" then parts[#parts + 1] = ("CHANNEL_STOP %s %s"):format(s(c.stop.spell), off(c.stop.t, t0)) end
  return table.concat(parts, ", ")
end

local function windowDetails(out, w, recovered)
  out[#out + 1] = ("window %s at +0.000 (GetTime %s, time %s, map %s): %s, %s close(s)%s"):format(s(w.id), s(w.t0),
    s(w.at), s(w.map), s(w.ended or "open"), s(w.closes), w.dropped and (", " .. s(w.dropped) .. " events dropped") or "")
  if type(w.cast) == "table" then out[#out + 1] = "  " .. castText(w.cast, w.t0) end
  if recovered then
    for _, line in ipairs(recovered.misplaced) do out[#out + 1] = "  misplaced " .. line end
  end
  for _, e in ipairs(list(w.ev)) do out[#out + 1] = ("  %s %s"):format(off(e.t, w.t0), eventText(e)) end
  for _, r in ipairs(list(w.receipts)) do
    out[#out + 1] = ("  receipt %s %sx%s"):format(off(r.t, w.t0), s(r.itemID), s(r.count))
  end
  for _, v in ipairs(list(w.verdicts)) do
    local decision = v.confirmed == true and "CONFIRMED" or v.confirmed == false and "UNCONFIRMED" or "UNKNOWN"
    out[#out + 1] = ("  verdict %s %s %sx%s %s %s%s%s"):format(off(v.t, w.t0), decision,
      s(v.itemID), s(v.qty), s(v.kind), s(v.how), v.reason and (" " .. s(v.reason)) or "", v.inferred and " inferred" or "")
  end
end

local function recordIndices(rows)
  -- A damaged list may have holes. Retain the original positions of readable rows.
  local indices, damaged = {}, rows ~= nil and type(rows) ~= "table"
  for i in pairs(list(rows)) do
    if type(i) == "number" and i >= 1 and i < 2 ^ 53 and i == math.floor(i) then
      indices[#indices + 1] = i
    else
      damaged = true
    end
  end
  table.sort(indices)
  return indices, damaged or (#indices > 0 and indices[#indices] ~= #indices)
end

-- A damaged event, slot, receipt or verdict list also breaks continuity.
-- Build a display-only copy in numeric order, never feed repaired data to scoring.
local function readableRows(rows)
  local indices, damaged = recordIndices(rows)
  -- Probe:BeginWindow initializes ev, receipts and verdicts even when empty.
  if rows == nil then damaged = true end
  local readable = {}
  for _, i in ipairs(indices) do
    if type(rows[i]) == "table" then
      readable[#readable + 1] = rows[i]
    else
      damaged = true
    end
  end
  return readable, damaged
end

local function timeRecorded(t)
  -- Probe stores Util.round(t, 3) for all loot-window timestamps.
  return num(t) and t >= 0 and t < math.huge and t == math.floor(t * 1000 + 0.5) / 1000
end

local function lootRead(name)
  return name == "LOOT_READY" or name == "LOOT_OPENED"
end

-- Probe:ReadSlot keeps a single source inline. Merged sources have
-- parallel lists, except that schema 2 recorded kinds alone. A false
-- ID or tag is a real placeholder and must count toward the length.
local function sourceCount(rows)
  local indices, damaged = recordIndices(rows)
  if not damaged then return #indices end
end

-- WoWEnv.guidKind derives IDs for these GUID types only. ReadSlot
-- records a tag for every plain, non-player GUID.
local function sourceComplete(kind, id, tag)
  if kind == nil then return id == nil and tag == nil end
  if type(kind) ~= "string" or kind == "" or kind == "<secret>" then return false end
  if kind == "Player" then return id == nil and tag == nil end
  if type(tag) ~= "string" or #tag ~= 6 then return false end
  if kind == "Creature" or kind == "GameObject" or kind == "Vehicle" or kind == "Pet" then
    return positiveInteger(id)
  end
  return id == nil
end

local function sourcesComplete(sl)
  if not sourceComplete(sl.srcKind, sl.srcId, sl.srcTag) then return false end
  local n = sourceCount(sl.srcKinds)
  if not n then return false end
  if n == 0 then
    return sl.srcKinds == nil and sl.srcIds == nil and sl.srcTags == nil
      and (not num(sl.nSources) or sl.nSources <= 1)
  end
  if n < 2 or (sl.nSources ~= nil and sl.nSources ~= n) then return false end
  for _, kind in ipairs(sl.srcKinds) do
    if type(kind) ~= "string" or kind == "" or kind == "<secret>" then return false end
  end
  if sl.srcKinds[1] ~= sl.srcKind then return false end
  if sl.srcIds == nil and sl.srcTags == nil then return true end
  if sourceCount(sl.srcIds) ~= n or sourceCount(sl.srcTags) ~= n then return false end
  for i, kind in ipairs(sl.srcKinds) do
    if not sourceComplete(kind, sl.srcIds[i] or nil, sl.srcTags[i] or nil) then return false end
  end
  return sl.srcIds[1] == (sl.srcId or false) and sl.srcTags[1] == (sl.srcTag or false)
end

-- Enum.LootSlotType (docs/research/forever-api.md). Without a plain
-- type, a secret link could be hiding an item.
local function itemSlot(sl, linkKind)
  if linkKind == "currency" then return false end
  local kind = sl.slotType
  if kind == 0 or kind == 2 or kind == 3 then return false end
  -- ReadSlot can still identify a currency without a readable type or link.
  if (kind == nil or kind == "<secret>") and sl.itemID == nil and positiveInteger(sl.currencyID) then return false end
  -- A lost stack can look empty. Only definite non-items are safe to ignore.
  return true
end

-- Probe:ReadSlot takes itemID from the link (WoWEnv.itemIDFromLink).
-- Money and empty slots have no item ID and can have zero or no quantity.
local function itemComplete(sl)
  local kind = sl.slotType
  if kind ~= nil and kind ~= "<secret>" and kind ~= 0 and kind ~= 1 and kind ~= 2 and kind ~= 3 then return false end
  local linked, invalid, linkKind, currency = linkedItem(sl)
  if invalid or linked ~= sl.itemID or currencyMismatch(sl, currency) then return false end
  -- The recorder takes the first item ID anywhere in the link. A damaged
  -- prefix can disagree with the hyperlink even if its payload is intact.
  local link = sl.link
  if link and tonumber(link:match("item:(%d+)")) ~= sl.itemID then return false end
  if linkKind == "currency" and kind == 1 then return false end
  -- Catch.LOOT_SLOT_ITEM is 1. An unreadable item link hides the ID
  -- but still leaves the slot type and quantity to check.
  if not itemSlot(sl, linkKind) then return sl.itemID == nil end
  if kind ~= 1 and sl.link == nil and sl.qty == "<secret>" then return true, true end
  if sl.link ~= "<secret>" and not positiveInteger(sl.itemID) then return false end
  return sl.qty == "<secret>" or positiveInteger(sl.qty), true
end

local CHANNEL_PART = { UNIT_SPELLCAST_CHANNEL_START = "start", UNIT_SPELLCAST_CHANNEL_STOP = "stop" }

-- Probe.UNIT_EVENTS, ForeverAPI 70862 UnitDocumentation.lua. All
-- six events require spellID. Probe stores a secret ID explicitly.
local SPELL_EVENT = {
  UNIT_SPELLCAST_SENT = true, UNIT_SPELLCAST_SUCCEEDED = true,
  UNIT_SPELLCAST_FAILED = true, UNIT_SPELLCAST_INTERRUPTED = true,
}

-- Probe:Append adds only the event name and timestamp to these
-- handlers' payloads. A renamed loot event must not lose its slots.
local SPELL_FIELDS = { e = true, t = true, name = true, spellID = true }
local CAST_FIELDS = { spell = true, name = true, t = true, start = true, stop = true }
local PART_FIELDS = { spell = true, name = true, t = true }

local function onlyFields(row, allowed)
  for key in pairs(row) do
    if not allowed[key] then return false end
  end
  return true
end

local function spellFields(id, name)
  if id == "<secret>" then return name == nil end
  -- Capture:Sanitize retains at most 300 bytes before its ellipsis.
  if name ~= nil and (type(name) ~= "string" or (#name > 300 and (#name ~= 303 or name:sub(-3) ~= "..."))) then return false end
  return positiveInteger(id)
end

-- CastPart may fill in channel events after the window opens, but
-- never before the cast itself. Neither part is required.
local function castComplete(cast, opened)
  if cast == nil then return true end
  if type(cast) ~= "table" or not timeRecorded(cast.t) or cast.t > opened then return false end
  if not onlyFields(cast, CAST_FIELDS) or not spellFields(cast.spell, cast.name) then return false end
  for _, part in ipairs({ "start", "stop" }) do
    local event = cast[part]
    if event ~= nil and (type(event) ~= "table" or not timeRecorded(event.t) or event.t < cast.t
      or not onlyFields(event, PART_FIELDS) or not spellFields(event.spell, event.name)) then return false end
  end
  return true
end

local function recoverWindow(w)
  local hiddenReason
  local ev, badEvents = readableRows(w.ev)
  -- BeginWindow may omit cast entirely. No other window field
  -- contains a SENT snapshot. Avoid treating a renamed cast as absent.
  local misplaced = {}
  for key, value in pairs(w) do
    if key ~= "cast" and type(value) == "table" and value.spell ~= nil then
      misplaced[#misplaced + 1] = castText(value, w.t0)
    end
  end
  local receipts, badReceipts = readableRows(w.receipts)
  local verdicts, badVerdicts = readableRows(w.verdicts)
  -- Probe:WindowFor begins with a loot read. Missing times or quantities
  -- can change which receipts back a verdict and how much they back.
  if not timeRecorded(w.t0) or not ev[1] or not lootRead(ev[1].e) or not castComplete(w.cast, w.t0) then
    badEvents = true
  end
  for _, r in ipairs(receipts) do
    if not timeRecorded(r.t) or not positiveInteger(r.itemID) or not positiveInteger(r.count) then badReceipts = true end
  end
  for _, v in ipairs(verdicts) do
    if type(v.confirmed) ~= "boolean" or not timeRecorded(v.t)
      or not positiveInteger(v.itemID) or not positiveInteger(v.qty) then badVerdicts = true end
  end
  local closes = 0
  for i, e in ipairs(ev) do
    if e.e == "LOOT_CLOSED" then closes = closes + 1 end
    if not timeRecorded(e.t) or type(e.e) ~= "string" or e.e == "" then badEvents = true end
    -- A preceding window may consult this age before openingChannel.
    local age = e.channelAge
    -- Probe records channel details only when sampling loot slots.
    if not lootRead(e.e) and (age ~= nil or e.channelSpell ~= nil) then badEvents = true end
    if age ~= nil and not (num(age) and age >= 0 and age < math.huge) then badEvents = true end
    if SPELL_EVENT[e.e] or CHANNEL_PART[e.e] then
      if not onlyFields(e, SPELL_FIELDS) or not spellFields(e.spellID, e.name) then badEvents = true end
    elseif e.spellID ~= nil or e.name ~= nil or (type(e.e) == "string" and e.e:find("^UNIT_SPELLCAST")) then
      -- No other Probe:Log payload has these fields. A lost SENT
      -- could otherwise make the next snapshot reuse a spent cast.
      badEvents = true
    end
    if lootRead(e.e) or e.slots ~= nil then
      local slots, badSlots = readableRows(e.slots)
      -- OnLoot iterates no slots when the count is secret.
      local count = e.n == "<secret>" and 0 or e.n
      if lootRead(e.e) and #slots ~= count then badSlots = true end
      for _, sl in ipairs(slots) do
        local complete, item = itemComplete(sl)
        if not complete or not sourcesComplete(sl) then badEvents = true end
        if item then
          if sl.qty == "<secret>" then
            hiddenReason = "secret item quantity"
          elseif sl.link == "<secret>" then
            hiddenReason = "secret item link"
          end
        end
      end
      if badSlots then
        badEvents = true
        ev[i] = setmetatable({ slots = slots }, { __index = e })
      end
    end
  end
  if closes ~= w.closes or (num(w.dropped) or 0) > 0 then badEvents = true end
  if (num(w.verdictsDropped) or 0) > 0 then badVerdicts = true end
  if badEvents or badReceipts or badVerdicts or #misplaced > 0 then
    table.sort(misplaced)
    return setmetatable({ ev = ev, receipts = receipts, verdicts = verdicts, misplaced = misplaced }, { __index = w })
  end
  return nil, hiddenReason
end

-- Probe compares full GUIDs. A suffix cannot prove equality, but two
-- disjoint sets of readable sources would have opened separate windows.
-- Include money and currency. Older captures lack some merged tags, so
-- only compare the kind for sources recorded without an ID and tag.
local function readSources(read)
  local keys = {}
  for _, sl in ipairs(read.slots) do
    if sl.srcKind then
      for i, kind in ipairs(sl.srcKinds or { sl.srcKind }) do
        local id, tag
        if sl.srcTags then
          id, tag = sl.srcIds[i], sl.srcTags[i]
        elseif i == 1 then
          id, tag = sl.srcId, sl.srcTag
        end
        keys[#keys + 1] = { kind = kind, id = id or nil, tag = tag or nil }
      end
    end
  end
  return keys
end

-- Each join without a known overlap uses one unknown tag. A later
-- read can force an earlier join to use a different candidate. Find
-- an augmenting path among these temporary keys, never edit the save.
local function assignSource(choices, visited)
  for key in pairs(choices) do
    if not visited[key] then
      visited[key] = true
      if not key.usedBy or assignSource(key.usedBy, visited) then
        key.usedBy = choices
        return true
      end
    end
  end
  return false
end

local function joinSources(earlier, current)
  if #current == 0 or #earlier == 0 then return true end
  local choices = {}
  for _, a in ipairs(earlier) do
    for _, b in ipairs(current) do
      if a.kind == b.kind then
        if not a.tag then choices[a] = true end
        if not b.tag then choices[b] = true end
        if a.tag and a.tag == b.tag and a.id == b.id then return true end
      end
    end
  end
  return assignSource(choices, {})
end

-- CastPart fills each channel field once, just before Log. Parts
-- inherited at opening need not match a later event of the same kind.
-- A part acquired after logging stops can also lack an event.
local function channelsMatch(snapshot, first, inheritedAt, untilTime)
  for _, key in ipairs({ "start", "stop" }) do
    local part, logged = snapshot[key], first[key]
    if logged then
      if not part then return false end
      if not inheritedAt or part.t > inheritedAt then
        local event = logged.event
        if part.t < logged.earliest or part.t > logged.latest
          or part.spell ~= event.spellID or part.name ~= event.name then return false end
      end
    elseif part and (not inheritedAt or part.t > inheritedAt) and part.t < untilTime then
      return false
    end
  end
  return true
end

local HALF_MS, ONE_MS = 0.0005, 0.001

-- Probe rounds GetTime to milliseconds, but stores channelAge as the
-- difference of the original readings. At half a millisecond, binary
-- multiplication can round in either direction. Find the first double
-- rounding to each tick using the recorder's floor(t * 1000 + 0.5).
-- This runs only in the offline Lua 5.1 report.
local function adjacent(t, direction)
  local mantissa, exponent = math.frexp(t)
  if mantissa == 0.5 and direction < 0 then exponent = exponent - 1 end
  -- Subnormal clocks still have a positive, constant spacing.
  local step = math.ldexp(1, exponent - 53)
  if step == 0 then step = math.ldexp(1, -1074) end
  return t + direction * step
end

local function boundary(tick)
  if tick <= 0 then return 0 end
  local t = (tick - 0.5) / 1000
  if math.floor(t * 1000 + 0.5) < tick then return adjacent(t, 1) end
  local prior = adjacent(t, -1)
  if math.floor(prior * 1000 + 0.5) >= tick then return prior end
  return t
end

local function earliestTime(t)
  return boundary(math.floor(t * 1000 + 0.5))
end

local function latestTime(t)
  return adjacent(boundary(math.floor(t * 1000 + 0.5) + 1), -1)
end

-- Each GetTime reading can round by half the distance to its next
-- representable value towards the other reading. Their difference can
-- therefore slightly exceed the nominal interval.
local function withinTicks(first, last, span)
  if last <= first + span then return true end
  if first == 0 then return false end
  local slack = ((adjacent(first, 1) - first) + (last - adjacent(last, -1))) / 2
  return last - first <= span + slack
end

-- Earliest raw reading that can reach t within the given interval.
-- Compare both endpoints once. Two successive comparisons could
-- allow the middle reading to round in both directions.
-- Subtracting the tick can round past a valid lower endpoint.
-- Expire compares a computed deadline directly. Only intervals
-- between clock samples allow opposite endpoint rounding.
local function previousTick(t, span, deadline)
  span = span or ONE_MS
  if t <= span then return 0 end
  local low, high = 0, t
  while true do
    local mid = low + (high - low) / 2
    if mid == low or mid == high then return high end
    if mid + span >= t or (not deadline and withinTicks(mid, t, span)) then high = mid else low = mid end
  end
end

-- Latest raw time reachable from this reading. Add the interval
-- before rounding the timestamp of the final read.
local function nextTick(t, span)
  local last = t + span
  while withinTicks(t, adjacent(last, 1), span) do last = adjacent(last, 1) end
  return last
end

-- Earliest rounded sample one GetTime call before Log.
local function firstSample(logged)
  return math.floor(previousTick(earliestTime(logged)) * 1000 + 0.5) / 1000
end

local function needsFishing(ctx, msg)
  return msg.e == "BAG_UPDATE_DELAYED" or msg.e == "ITEM_PUSH"
    or (msg.e:sub(1, 15) == "UNIT_SPELLCAST_" and not ctx.spells[msg.spellID])
end

-- A part absent in the preceding snapshot can first appear at the
-- exact opening time only via the new window's own channel event.
local function gainedAtOpening(w, key, part, samples)
  local present = samples[w.ev[1]] or w.ev[1].t
  for i = 2, #w.ev do
    local e = w.ev[i]
    if e.e == "UNIT_SPELLCAST_SENT" or present > w.t0 or not withinTicks(latestTime(w.t0), earliestTime(e.t), ONE_MS) then return false end
    if CHANNEL_PART[e.e] == key then return part.spell == e.spellID and part.name == e.name end
    present = samples[e] or e.t
  end
  return false
end

-- Probe snapshots the latest SENT. A replacement cast gets its
-- channel data even though it no longer updates the old snapshot.
local function sameCast(opening, lastSent, successor, channels, untilTime, gained, samples)
  local nextCast, nextAt = successor.cast, successor.t0
  if lastSent then
    if nextCast then
      for _, key in ipairs({ "start", "stop" }) do
        local part = nextCast[key]
        if part and channels[key] then gained[part] = false end
        if part and part.t == nextAt and not channels[key] and untilTime > nextAt then
          if not gainedAtOpening(successor, key, part, samples) then return false end
          gained[part] = true
        end
      end
    end
    return nextCast and nextCast.t <= lastSent.t and nextCast.spell == lastSent.spellID
      and nextCast.name == lastSent.name and channelsMatch(nextCast, channels, nil, math.min(untilTime, nextAt))
  end
  if not opening or not nextCast then return opening == nextCast end
  if nextCast.t ~= opening.t or nextCast.spell ~= opening.spell or nextCast.name ~= opening.name then return false end
  -- CastPart fills each part only once. A later snapshot of this cast
  -- can gain a part, but cannot lose or change an existing one.
  for _, part in ipairs({ "start", "stop" }) do
    local a, b = opening[part], nextCast[part]
    if a and (not b or a.t ~= b.t or a.spell ~= b.spell or a.name ~= b.name) then return false end
    if a then gained[b] = false end
    if not a and b and b.t < nextAt then return false end
    if not a and b and b.t == nextAt then
      if not gainedAtOpening(successor, part, b, samples) then return false end
      gained[b] = true
    end
  end
  return true
end

-- CastPart only writes to the current window before another SENT
-- replaces its cast. It may write after the window has stopped logging.
local function channelAfter(cast, at)
  return cast and ((cast.start and cast.start.t > at) or (cast.stop and cast.stop.t > at))
end

-- Only the final SENT can supply the successor's snapshot. A later
-- SENT during a gap may replace it. Use the same lower bound on the
-- end of logging as sameCast. Only a close can start a five-second tail.
local function replacementEvent(w, successor, sample)
  if not successor or not successor.cast then return end
  local sent, bound = nil, w.ev[#w.ev].t
  for _, e in ipairs(w.ev) do
    if e.e == "UNIT_SPELLCAST_SENT" then sent = e end
    if e.e == "LOOT_CLOSED" then
      local tail = earliestTime(sample[e] or e.t) + Report.WINDOW_TAIL
      bound = math.max(bound, math.floor(adjacent(tail, 1) * 1000 + 0.5) / 1000)
    end
  end
  if w.ended == "next" or successor.cast.t < bound then return sent end
end

-- Additional Env.now() calls between dispatch and Log in Probe's handlers.
local READS_BEFORE_LOG = {
  LOOT_READY = 1, LOOT_OPENED = 1, UNIT_SPELLCAST_SENT = 1,
  UNIT_SPELLCAST_CHANNEL_START = 2, UNIT_SPELLCAST_CHANNEL_STOP = 1,
}


-- Keep the intersection across continuous openings. No channel starts
-- before GetTime zero.
local function constrain(clock, lower, upper)
  -- A late logged START and an unlogged replacement after expiry
  -- can both fit one read. Keep the hole between those intervals.
  if clock.gap then
    if lower > clock.upper then lower = math.max(lower, clock.gap) end
    if upper >= clock.gap and lower <= clock.upper then
      clock.gapEnd = math.min(clock.gapEnd, upper)
    else
      if lower > clock.upper then clock.upper = clock.gapEnd end
      clock.gap, clock.gapEnd = nil, nil
    end
  end
  clock.lower = math.max(clock.lower or 0, lower)
  clock.upper = math.min(clock.upper or math.huge, upper)
  return clock.lower <= clock.upper
end

-- The subtraction Probe actually saved is monotone in the channel
-- time. Inverting it can lose a bit in either direction. Bisect until
-- the two bounds are adjacent doubles to retain valid endpoint ties.
local function channelBound(opened, age, upper)
  if not upper and opened <= age then return 0 end
  if upper and age == 0 then return opened end
  local low, high = 0, opened
  while true do
    local mid = low + (high - low) / 2
    if mid == low or mid == high then return upper and low or high end
    local elapsed = opened - mid
    if elapsed > age or (upper and elapsed == age) then low = mid else high = mid end
  end
end

-- SavedVariables writes channelAge with up to 16 significant digits
-- (docs/research/curator-addon.md, Float precision). Include the raw
-- neighbours that serialize to exactly the same saved number.
-- The replay fixture generator uses Lua 5.1 tostring instead. Only
-- accept its shorter round trip on explicitly marked synthetic data.
local function ageEndpoint(age, direction, synthetic, first)
  if age == 0 then return 0 end
  local function matches(raw)
    if synthetic then return tonumber(tostring(raw)) == age end
    if tonumber(("%.16g"):format(raw)) == age then return true end
    -- Both December mob captures include decimal ties that match
    -- rounding to 17 significant digits, then rounding a final 5 up
    -- to 16. The 15 digits after the point fit exactly in a double.
    local whole, fraction, power = ("%.16e"):format(raw):match("^(%d)%.(%d+)5e(.+)$")
    if not whole then return false end
    local tail = tonumber(fraction) + 1
    if tail == 1e15 then whole, tail = tonumber(whole) + 1, 0 end
    return tonumber(("%d.%015.0fe%s"):format(whole, tail, power)) == age
  end
  local value = age
  while true do
    local nearby = adjacent(value, direction)
    if nearby == value or not matches(nearby) then break end
    value = nearby
  end
  -- Both clock readings are multiples of the START spacing.
  -- Round each endpoint inward. The closest step to the saved
  -- number need not be the one that produced it.
  if first and first > 0 then
    local step = adjacent(first, 1) - first
    if step > adjacent(value, 1) - value then
      local round = direction < 0 and math.ceil or math.floor
      local candidate = round(value / step) * step
      if candidate ~= age and not matches(candidate) then return age, false end
      return candidate
    end
  end
  return value
end

-- A forced halfway tie places START half a step off the time grid.
-- Every age with that spacing must then end on an even last bit.
-- Remember the incompatible steps throughout this channel, including
-- earlier and later windows. Ambiguous saved numbers can round either way.
local function noteAge(clock, youngest, oldest)
  if youngest ~= oldest or math.frexp(youngest) * 2 ^ 53 % 2 == 0 then return true end
  local spacing = adjacent(youngest, 1) - youngest
  if clock.tie == spacing then return false end
  clock.odd = clock.odd or {}
  clock.odd[spacing] = true
  return true
end

-- WindowFor precedes the first Log by at most one clock tick.
local function firstOpening(w, clock)
  local fromLog = previousTick(earliestTime(w.ev[1].t))
  return math.max(earliestTime(w.t0), clock.arrival or 0, fromLog)
end

-- Distinct readings must differ by at least one representable
-- step. The smallest such step occurs at the earliest reading.
local function spansStep(first, oldest)
  return oldest == 0 or first == 0 or oldest >= first - adjacent(first, -1)
end

-- Bound the previous opening by the same forward subtraction.
-- Adding the age back to the channel time can round past a valid tie.
local function earliestReading(low, high, age, clock, synthetic)
  if not age then return low end
  age = math.max(ageEndpoint(age, -1, synthetic, clock.lower), clock.minimum and clock.minimum.value or 0)
  if low - clock.lower >= age then return low end
  while true do
    local mid = low + (high - low) / 2
    if mid == low or mid == high then return high end
    if mid - clock.lower >= age then high = mid else low = mid end
  end
end

-- A repeat after a close had to rejoin within two seconds of
-- WindowFor. The Log immediately before that read, including a
-- paired close, can narrow the opening that ended the prior window.
local function rejoinFloor(w, history, first)
  local samples, openingAge = history.sample, w.ev[1].channelAge
  local previous, closed = first, false
  for _, e in ipairs(w.ev) do
    if e.e == "UNIT_SPELLCAST_CHANNEL_START" then openingAge = nil end
    if e ~= w.ev[1] and lootRead(e.e) then
      local read = math.max(previous, previousTick(earliestTime(e.t)))
      if samples[e] then read = math.max(read, previousTick(earliestTime(samples[e]), 2 * ONE_MS)) end
      local high = latestTime(w.t0)
      -- Before another START, both ages measure the same channel.
      -- Invert the two subtractions to retain representable ties.
      if num(openingAge) and openingAge >= 0 and num(e.channelAge) and e.channelAge >= 0 then
        local oldest = ageEndpoint(e.channelAge, 1, history.synthetic)
        local clock = { lower = channelBound(read, oldest, false) }
        first = earliestReading(first, high, openingAge, clock, history.synthetic)
      end
      while closed and first < high and read - first > Report.SAME_WINDOW_SECONDS do
        local mid = first + (high - first) / 2
        if mid == first or mid == high then first = high; break end
        if read - mid > Report.SAME_WINDOW_SECONDS then first = mid else high = mid end
      end
      closed = false
    end
    if e.e == "LOOT_CLOSED" then closed = true end
    previous = earliestTime(samples[e] or e.t)
  end
  return first
end

local function openingChannel(w, history)
  local sample = history.sample[w.ev[1]]
  if sample then
    history.clock.arrival = math.max(history.clock.arrival or 0, previousTick(earliestTime(sample), 2 * ONE_MS))
  end
  local low, high = firstOpening(w, history.clock), history.openBy
  history.openFloor = low
  low = rejoinFloor(w, history, low)
  history.clock.arrival = low
  if low > high then return false end
  local read, gained = w.ev[1], history.gained
  local age, start = read.channelAge, w.cast and w.cast.start
  local bound = history.sample.start[read]
  if bound and (not age or not constrain(history.clock, bound, math.huge)) then return false end
  local after = start and (start.t > w.t0 or
    (start.t == w.t0 and gained[start] ~= false and gainedAtOpening(w, "start", start, history.sample)))
  if age == nil then
    if read.channelSpell ~= nil or (start and not after) then return false end
    if start then gained[start] = true end
    return true
  end
  if not spellFields(read.channelSpell) then return false end
  local clock = history.clock
  clock.minimum, clock.nextMinimum = clock.nextMinimum or clock.minimum, nil
  if not num(age) or not (age >= 0 and age < math.huge) then return false end
  local youngest, oldest = ageEndpoint(age, -1, history.synthetic), ageEndpoint(age, 1, history.synthetic)
  youngest = math.max(youngest, clock.minimum and clock.minimum.value or 0)
  if youngest > oldest or youngest > high or not spansStep(low, oldest) then return false end
  if not noteAge(clock, youngest, oldest) then return false end
  if not constrain(clock, channelBound(low, oldest, false), channelBound(high, youngest, true)) then return false end
  if not w.cast then return true end
  -- Without an inherited part, the opening channel precedes SENT.
  -- A different channel must start after the part. Only the same
  -- START can sample lastChannel one tick before CastPart.
  local before = (not start or after) and clock.lower <= latestTime(w.cast.t)
  local earliest = start and earliestTime(start.t)
  if start and read.channelSpell == start.spell then earliest = previousTick(earliest) end
  if start then earliest = math.max(earliestTime(w.cast.t), earliest) end
  local inherited = start and start.t <= w.t0 and not gained[start] and earliest <= (clock.gapEnd or clock.upper)
  if not inherited then
    if not before then return false end
    if start then gained[start] = true end
    return constrain(clock, 0, latestTime(w.cast.t))
  end
  return before or constrain(clock, earliest, math.huge)
end

local function earliestOpening(w, history)
  local clock = history.clock
  local low = firstOpening(w, clock)
  return earliestReading(low, latestTime(w.t0), w.ev[1].channelAge, clock, history.synthetic)
end

local function startClock(lastStart, history)
  -- The handler samples the channel after the preceding event,
  -- before CastPart and up to two ticks before Log.
  local earliest, latest = lastStart.earliest, latestTime(lastStart.event.t)
  earliest = math.max(earliest, history.readAt)
  local first = lastStart.part
  if first then
    earliest = math.max(earliest, previousTick(earliestTime(first.t)))
    latest = math.min(latest, latestTime(first.t))
  end
  return { lower = earliest, upper = latest }
end

-- A START replaces the channel clock. Unlike SENT it survives the
-- following cast. Without a START, advancing openings preserve it.
local function channelContinues(w, successor, lastStart, history, gap, replaced)
  local prior, read = history.lastRead, successor.ev[1]
  local age = read.channelAge
  if lastStart then history.clock = lastStart.clock end
  -- CastPart still writes the original snapshot after expiry, even
  -- if another SENT later replaces the cast before the next window.
  local part = w.cast and w.cast.start
  local late = gap and not lastStart and part and part.t > w.t0
  if late then
    local first = earliestTime(part.t)
    if read.channelSpell == part.spell then first = previousTick(first) end
    gap = math.max(gap, first)
  end
  local keep
  if not prior then
    keep = num(age) and read.channelSpell == lastStart.event.spellID
  elseif not late and prior.channelSpell == read.channelSpell then
    keep = prior.channelAge == nil and age == nil or
      (num(age) and num(prior.channelAge) and age >= prior.channelAge)
  end
  -- A continuing channel gives an elapsed time independent of the
  -- two rounded timestamps. Include rounding of each subtraction,
  -- the timeout addition and numeric serialization.
  if keep and gap and history.expiryAge then
    local youngest = ageEndpoint(history.expiryAge, -1, history.synthetic)
    local oldest = ageEndpoint(age, 1, history.synthetic)
    local elapsed = adjacent(oldest, 1) - math.max(0, adjacent(youngest, -1))
    local duration = w.ended == "tail" and Report.WINDOW_TAIL or Report.WINDOW_TIMEOUT
    local slack = adjacent(gap, 1) - gap
    if elapsed + slack < duration then keep = false end
    -- Both channel ages are exact differences if both readings are
    -- within a factor of two of START (Sterbenz). In that case even
    -- equality cannot expire the window. Compare with the correctly
    -- rounded sum, as Probe:Expire does.
    local latest = latestTime(successor.t0)
    if 2 * history.clock.lower >= latest and oldest <= youngest + duration then
      -- Adding the duration can round up. Only use an equality when
      -- the exact sum did not round below the saved age.
      local sum = youngest + duration
      local large, small = math.max(youngest, duration), math.min(youngest, duration)
      if oldest < sum or small >= sum - large then keep = false end
    end
  end
  if replaced then keep = false end
  -- Only an unlogged START can change the channel in a gap. If both
  -- histories fit, let the successor's age and cast narrow them.
  if gap and num(age) and age >= 0 and latestTime(successor.t0) - gap >= ageEndpoint(age, -1, history.synthetic) then
    local clock = history.clock
    -- A possible unlogged START may replace the previous alignment.
    -- Leave the earlier reads with their original rounding
    -- constraints even when a new alignment can start here.
    local nextClock = {}
    for key, value in pairs(clock) do nextClock[key] = value end
    clock, history.clock = nextClock, nextClock
    clock.odd, clock.tie, clock.minimum = nil, nil, nil
    if not keep then
      history.clock = { lower = math.max(clock.lower or 0, gap), upper = math.huge }
    elseif gap > clock.upper then
      clock.gap, clock.gapEnd = gap, math.huge
    else
      clock.upper = math.huge
    end
    return true
  end
  return keep
end

-- A repeat samples the age in WindowFor before its Log timestamp.
-- Keep the age and intersect its possible channel times with earlier
-- reads until a fresh START replaces the clock.
local function repeatChannel(e, previous, lastStart, history, readBy)
  local prior, age = history.lastRead, e.channelAge
  local spell = prior and prior.channelSpell
  if not prior then spell = lastStart.event.spellID end
  if e.channelSpell ~= spell then return false end
  history.lastRead = e

  -- A later age can already have moved history.readAt. Keep
  -- the independent dispatch floor for this repeat as well.
  local floor = math.max(earliestTime(previous), previousTick(earliestTime(e.t)))
  local sample = history.sample[e]
  if sample then floor = math.max(floor, previousTick(earliestTime(sample), 2 * ONE_MS)) end
  history.readFloor = floor
  local first = math.max(history.readAt, floor)
  history.readAt = first
  if not spell then return age == nil end
  if not num(age) or not (age >= 0 and age < math.huge) or (prior and age < prior.channelAge) then return false end
  -- Save the dispatch constraint on this channel. A future age can
  -- narrow the possible START but cannot move this read past it.
  local last = math.min(latestTime(e.t), readBy)
  if first > last then return false end
  local clock = lastStart and lastStart.clock or history.clock
  -- The repeat itself can move START across a power of two.
  -- Recheck both endpoints until narrowing the interval leaves
  -- the lower bound unchanged. Each move can only remove ages.
  local youngest, oldest, lower
  repeat
    lower = clock.lower
    local possible, possibleEnd
    youngest, possible = ageEndpoint(age, -1, history.synthetic, lower)
    oldest, possibleEnd = ageEndpoint(age, 1, history.synthetic, lower)
    if possible == false or possibleEnd == false or youngest > oldest then return false end
    if youngest > last or not spansStep(first, oldest) then return false end
    if not constrain(clock, channelBound(first, oldest, false), channelBound(last, youngest, true)) then
      return false
    end
  until lower == clock.lower
  if not noteAge(clock, youngest, oldest) then return false end
  history.readAt = earliestReading(first, last, age, clock, history.synthetic)
  return true
end

-- A later START can leave two independent channel clocks bounding
-- a repeat. Use the clock that was active at opening to obtain its
-- latest possible timestamp, as in earliestOpening.
local function latestReading(low, high, age, clock, synthetic)
  if not age then return high end
  local upper = clock.gapEnd or clock.upper
  local oldest = ageEndpoint(age, 1, synthetic, clock.lower)
  if high - upper <= oldest then return high end
  while true do
    local mid = low + (high - low) / 2
    if mid == low or mid == high then return low end
    if mid - upper <= oldest then low = mid else high = mid end
  end
end

local function latestOpening(w, history)
  return latestReading(firstOpening(w, history.clock), history.openBy, w.ev[1].channelAge,
    history.clock, history.synthetic)
end

-- Bound the unrounded difference behind one recorded age. The
-- subtraction is exact for operands within a factor of two (Sterbenz).
-- Otherwise it may round up to half a step, including the midpoint
-- only when the last bit of the stored double is even.
local function ageError(age, direction, latest, clock)
  if age == 0 or 2 * clock.lower >= latest then return 0, true end
  local spacing = math.abs(adjacent(age, direction) - age)
  -- Half a coarser step is a whole number of these finer
  -- steps. With that START the subtraction cannot round.
  if clock.tie and clock.tie / 2 >= spacing then return 0, true end
  -- Both timestamps are multiples of START's smallest possible step.
  -- If the age grid is at least that fine, no rounding was possible.
  if clock.lower > 0 and adjacent(clock.lower, 1) - clock.lower >= spacing then return 0, true end
  return spacing / 2, math.frexp(age) * 2 ^ 53 % 2 == 0
end

-- Both readings are multiples of the smallest possible START
-- spacing. Their difference is on that grid too. A saved age may
-- represent neighbours that no actual clock pair could produce.
local function clockAge(value, direction, history)
  local age = ageEndpoint(value, direction, history.synthetic, history.clock.lower)
  if direction < 0 then age = math.max(age, history.clock.minimum and history.clock.minimum.value or 0) end
  -- A forced half-step START can produce only even last
  -- bits at this spacing, including at serialized endpoints.
  if history.clock.tie == adjacent(age, 1) - age and math.frexp(age) * 2 ^ 53 % 2 ~= 0 then
    age = adjacent(age, -direction)
  end
  local first = history.clock.lower
  if first == 0 or age == 0 then return age end
  local step = adjacent(first, 1) - first
  if step <= adjacent(age, 1) - age then return age end
  if direction < 0 then return math.ceil(age / step) * step end
  return math.floor(age / step) * step
end

-- The readings share a clock. Their exact difference must be a
-- multiple of the earlier reading's step, even when both ages lie on
-- a finer grid. Measure from the largest elapsed time down to its
-- preceding multiple and check that it is still inside the interval.
local function gridFits(first, last, age, nextAge, slack, step, history, upperTie)
  if step == 0 then return true end
  local a = clockAge(first.channelAge, 1, history)
  local b = clockAge(last.channelAge, -1, history)
  local left, aTie = ageError(a, 1, latestTime(first.t), history.clock)
  local right, bTie = ageError(b, -1, latestTime(last.t), history.clock)
  local width = (a - age) + (nextAge - b) + slack + left + right
  local distance = ((nextAge % step) - (age % step) + slack) % step
  -- An open upper endpoint cannot supply the last multiple.
  -- An exact lower endpoint needs both roundings to include it.
  if distance == 0 and not upperTie then distance = step end
  return distance < width or (distance == width and aTie and bTie)
end

-- Compare two readings of one channel. A split needs the greatest
-- possible difference, a repeat the least. Use FastTwoSum to keep
-- the residual of nextAge - age, whose operands are nonnegative and
-- in descending order for a potential split.
local function intervalFits(first, last, earlier, limit, history, split)
  local direction = split and 1 or -1
  local age = clockAge(first.channelAge, -direction, history)
  local nextAge = clockAge(last.channelAge, direction, history)
  if nextAge < age then return not split end
  local elapsed = nextAge - age
  local residual = (nextAge - elapsed) - age
  local left, leftTie = ageError(age, -direction, latestTime(first.t), history.clock)
  local right, rightTie = ageError(nextAge, direction, latestTime(last.t), history.clock)
  local excess = (elapsed - limit) + residual + direction * (left + right)
  -- The elapsed time is a multiple of the earlier timestamp's step.
  -- Half a step above two rounds to two, so a split must pass it.
  local step = earlier > 0 and adjacent(earlier, 1) - earlier or 0
  local midpoint = limit > 0 and (adjacent(limit, 1) - limit) / 2 or 0
  local threshold = step > midpoint and 0 or midpoint
  if split then
    if not gridFits(first, last, age, nextAge, left + right, step, history, leftTie and rightTie) then return false end
    if excess <= midpoint then return false end
    threshold = threshold + step
    -- One saved age can represent several raw readings. The one that
    -- ended this split is also the one that starts the next. Keep the
    -- least possible age, adding the small corrections together so
    -- that incrementing across a power of two does not lose a step.
    local sum = age + limit
    local large, small = math.max(age, limit), math.min(age, limit)
    local error = small - (sum - large)
    -- One middle reading cannot round down to end a split and
    -- up to justify a later request. Preserve any fraction of a
    -- step beyond the stored minimum, even across a guard reset.
    local clock, slack = history.clock, left
    -- A lower bound also carries the rounding required to
    -- reach it. False excludes the endpoint, zero is exact,
    -- and a positive value requires that halfway spacing.
    local edge = leftTie and left
    local function common(a, b)
      if not a or not b then return false end
      if a == b or b == 0 then return a end
      if a == 0 then return b end
      return false
    end
    local function carry(bound)
      local available = (age - bound.sum) + bound.slack
      if available < slack then
        slack, edge = available, bound.edge
      elseif available == slack then
        edge = common(edge, bound.edge)
      end
    end
    if clock.minimum then carry(clock.minimum) end
    if clock.selected then carry(clock.selected) end
    if history.chain then
      local chain = history.chain
      if chain.sum then carry(chain) end
      chain.sum, chain.slack, chain.edge = sum, slack - error - threshold, edge
    end
    slack = slack - error - threshold
    local margin = (nextAge - sum) + right + slack
    if margin < 0 then return false end
    if margin == 0 then
      if not edge then return false end
      left, leftTie, excess = edge, true, threshold
    end
    -- A joined read and the original opening can both constrain
    -- the successor. Keep whichever requires the later instant.
    local prior = clock.nextMinimum
    local difference = prior and (sum - prior.sum) + prior.slack
    if not prior or difference > slack then
      clock.nextMinimum = { value = sum - slack, sum = sum, slack = slack, edge = edge }
    elseif difference == slack then
      prior.edge = common(edge, prior.edge)
    end
  end
  if excess == threshold then
    if not leftTie or not rightTie then return false end
    if left > 0 and right > 0 and left ~= right then return false end
    local spacing, clock = 2 * math.max(left, right), history.clock
    if spacing > 0 then
      if clock.tie and clock.tie ~= spacing then return false end
      if clock.odd and clock.odd[spacing] then return false end
      clock.tie = spacing
    end
    return true
  end
  return direction * (excess - threshold) > 0
end

local function repeatDeadline(latest, limit)
  local deadline = latest + limit
  if deadline - latest > limit then deadline = adjacent(deadline, -1) end
  if adjacent(deadline, 1) - latest <= limit then deadline = adjacent(deadline, 1) end
  return deadline
end

-- A joined read also imposes an upper bound on its channel. Later
-- reads of the same channel must not push it past the deadline.
local function possibleRepeat(w, read, lastStart, history)
  local limit = Report.SAME_WINDOW_SECONDS
  local latest = latestOpening(w, history)
  if history.readAt - latest > limit then return false end
  if not read.channelAge then return true end
  if not lastStart then
    return intervalFits(w.ev[1], read, earliestOpening(w, history), limit, history, false)
  end
  local deadline = repeatDeadline(latest, limit)
  local youngest = ageEndpoint(read.channelAge, -1, history.synthetic, lastStart.clock.lower)
  return constrain(lastStart.clock, 0, channelBound(deadline, youngest, true))
end

-- A source-less repeat after close joins through two seconds. The
-- next split must also come strictly after every such joined read.
local function possibleSplit(w, successor, lastStart, earlier, history)
  local age, nextAge = w.ev[1].channelAge, successor.ev[1].channelAge
  local limit, latest = Report.SAME_WINDOW_SECONDS, latestTime(successor.t0)
  if latest - earlier <= limit then return false end
  -- START replaces the channel but never undoes a joined repeat.
  -- Apply the absolute lower bound to the successor's opening too.
  local first = earlier + limit
  while first - earlier <= limit do first = adjacent(first, 1) end
  if history.joinedAt then first = math.max(first, adjacent(history.joinedAt, 1)) end
  if first > latest then return false end
  history.clock.arrival = first
  local joined = history.joined
  -- WindowFor imposes this interval even if the callback
  -- search later finds a stricter minimum for its first read.
  local function splitAfter(read, at, span)
    local bound = history.requestBounds[read]
    bound.following, bound.span = successor.ev[1], span
    return intervalFits(read, successor.ev[1], at, span, history, true)
  end
  if joined and not splitAfter(joined.read, joined.at, 0) then return false end
  if age and not lastStart then return splitAfter(w.ev[1], earlier, limit) end
  if lastStart then
    -- The latest channel must permit the new opening to occur after
    -- the split. Keep this lower bound for later reads of that channel.
    local oldest = clockAge(nextAge, 1, history)
    if clockAge(nextAge, -1, history) > oldest then return false end
    return constrain(history.clock, channelBound(first, oldest, false), math.huge)
  end
  return successor.t0 >= w.t0 + limit - HALF_MS
end

-- Any unlogged cast or newly filled part visible in these snapshots
-- bounds expiry from above. CastPart can still update the old record
-- in a gap, even if the next SENT replaces it before the next opening.
local function firstAfterExpiry(w, successor, lastSent, openingParts, channels, samples)
  local after = successor and latestTime(successor.t0) or math.huge
  local nextCast = successor and successor.cast
  if nextCast and not sameCast(w.cast, lastSent, successor, channels, 0, {}, samples) then
    after = math.min(after, latestTime(nextCast.t))
  end
  for _, key in ipairs({ "start", "stop" }) do
    local old = w.cast and w.cast[key]
    if old and old.t > w.t0 and not openingParts[key] then
      after = math.min(after, latestTime(old.t))
    end
    if nextCast and lastSent and nextCast[key] and not channels[key] then
      after = math.min(after, latestTime(nextCast[key].t))
    end
  end
  return after
end

-- Dispatch checks expiry before each handler. The previous Log
-- and the current handler's intervening clock reads both bound it.
local function dispatchAt(last, previous, snapshot)
  local delay = (1 + (READS_BEFORE_LOG[last.e] or 0)) * ONE_MS
  local through = math.max(earliestTime(previous), previousTick(earliestTime(last.t), delay))
  -- SENT and CastPart sample before Log. If the snapshot retained
  -- that read, one fewer tick can separate it from dispatch.
  local key = CHANNEL_PART[last.e]
  local part = snapshot and (last.e == "UNIT_SPELLCAST_SENT" and snapshot or snapshot[key])
  if part then through = math.max(through, previousTick(earliestTime(part.t), delay - ONE_MS)) end
  return through
end

-- Consecutive reads on the same channel measure elapsed time
-- independently of their rounded Log times. Expire runs one clock
-- read before WindowFor, so allow that tick and arithmetic rounding.
local function readInTime(age, nextAge, duration, activeBy, synthetic, prior)
  if not age then return true end
  local first = adjacent(ageEndpoint(age, 1, synthetic), 1)
  local last = adjacent(ageEndpoint(nextAge, -1, synthetic), -1)
  local rounding = 2 * (adjacent(activeBy, 1) - activeBy)
  return last - first <= duration + (prior and 0 or ONE_MS) + rounding
end

-- Probe:Append and Capture:Event sanitize the same fields separately.
-- Ignore only the event timestamp. Capture:Sanitize caps nesting at
-- three tables per field, so malformed inputs cannot recurse forever.
local function samePayload(a, b, depth)
  if a == b then return true end
  if depth > 3 or type(a) ~= "table" or type(b) ~= "table" then return false end
  for k, v in pairs(a) do
    if (depth > 0 or k ~= "t") and not samePayload(v, b[k], depth + 1) then return false end
  end
  for k in pairs(b) do if a[k] == nil and (depth > 0 or k ~= "t") then return false end end
  return true
end

local function copyTimeFits(e, match)
  return match.t >= e.t and withinTicks(latestTime(e.t), earliestTime(match.t), ONE_MS)
end

local function paired(e, match)
  return match and samePayload(e, match, 0) and timeRecorded(match.t) and copyTimeFits(e, match)
end

-- A hole or an unreadable event breaks alignment with older entries.
-- Only use the consecutive suffix whose event kinds are still known.
local function eventSuffix(events)
  local indices = recordIndices(events)
  local first = #indices + 1
  for i = #indices, 1, -1 do
    local k = indices[i]
    if indices[i + 1] and indices[i + 1] ~= k + 1 then break end
    local e = events[k]
    if type(e) ~= "table" or type(e.e) ~= "string" or e.e == "" then break end
    if lootRead(e.e) then
      -- Only OnLoot writes slots. An incomplete or renamed read
      -- can otherwise shift all older samples by one position.
      local slots, bad = readableRows(e.slots)
      -- OnLoot iterates zero slots when the count is secret.
      local count = e.n == "<secret>" and 0 or e.n
      if bad or #slots ~= count then break end
    elseif e.slots ~= nil then
      break
    end
    first = i
  end
  local ring = {}
  for i = first, #indices do ring[#ring + 1] = events[indices[i]] end
  return ring
end

-- Probe:Unfiled is the only ring-only writer while a window is active.
local function skipVerdicts(ring, at, finish)
  while at <= finish do
    local kind = ring[at].e
    if kind ~= "CATCH_CONFIRMED" and kind ~= "CATCH_UNCONFIRMED" then break end
    at = at + 1
  end
  return at
end

-- An alternative match is possible if the extra event could have
-- arrived after expiry. Dispatch can coincide with its ring entry.
local function outsideWindow(w, j, row, following)
  if not timeRecorded(row.t) then return false end
  -- The general log also spans logins. On a reset clock a new
  -- session can log events before its first retained window.
  if following and session(w) ~= session(following.w) and row.t <= following.w.t0 then return true end
  if w.ended == "timeout" then
    local read = j == 1 and earliestTime(w.t0) or previousTick(earliestTime(w.ev[j].t))
    return latestTime(row.t) > read + Report.WINDOW_TIMEOUT
  elseif w.ended == "tail" then
    for i = #w.ev, 1, -1 do
      if w.ev[i].e == "LOOT_CLOSED" then
        return latestTime(row.t) > earliestTime(w.ev[i].t) + Report.WINDOW_TAIL
      end
    end
  end
  return false
end

-- Any other intervening event also belongs in the window. After
-- its last event the ring can include activity outside the window.
local function loggedInterval(w, j, last, ring, at, finish, shifted, following)
  local mismatch, closes = false, nil
  for k = j + 1, last do
    at = skipVerdicts(ring, at, finish)
    -- A duplicate can include the read alone or a prefix of
    -- the following events. An unrelated event rules it out.
    if at > finish then return shifted or false, mismatch, closes end
    if w.ev[k].e ~= ring[at].e then return false end
    if not samePayload(w.ev[k], ring[at], 0) then
      if shifted then return false end
      mismatch = true
    elseif paired(w.ev[k], ring[at]) then
      closes = closes or {}
      closes[w.ev[k]] = ring[at].t
    end
    at = at + 1
  end
  -- A split hands the active window directly to the next read.
  if not shifted and last == #w.ev and w.ended ~= "next" then return true, mismatch, closes end
  at = skipVerdicts(ring, at, finish)
  return at > finish or (last == #w.ev and outsideWindow(w, j, ring[at], following)), mismatch, closes
end

-- Match a suffix of the window to the beginning of the ring.
local function tailMatch(w, start, rows, n)
  for i = 1, n do
    if not paired(w.ev[start + i], rows[i].event) then return false end
  end
  return true
end

-- A damaged timestamp alone cannot force the end of the window
-- further into the ring. Only a time compatible with a recorded
-- event establishes that this position was still active.
local function activeSample(w, read, msg, cutoff)
  -- Anything logged before the last window event also predates
  -- expiry, even if the final dispatch happened at the deadline.
  if not timeRecorded(msg.t) or (msg.t >= w.ev[#w.ev].t and latestTime(msg.t) > cutoff) then return false end
  for j = #w.ev, read + 1, -1 do
    if w.ev[j].e == msg.e and paired(w.ev[j], msg) then return true end
  end
  return false
end

-- Probe records the first START and STOP of the final cast.
-- A timestamp later than the corresponding Log proves replacement
-- even when both SENTs rounded to the same millisecond.
local function replacedCast(w, cast)
  local parts = {}
  for j = #w.ev, 1, -1 do
    local e = w.ev[j]
    if e.e == "UNIT_SPELLCAST_SENT" then
      if cast.t > e.t or cast.spell ~= e.spellID or cast.name ~= e.name then return true end
      for key, event in pairs(parts) do
        local part = cast[key]
        if not part or part.t > event.t or part.spell ~= event.spellID or part.name ~= event.name then return true end
      end
      return false
    end
    local key = CHANNEL_PART[e.e]
    if key then parts[key] = e end
  end
  return not w.cast or cast.t > w.cast.t
end

-- The replacement must follow the preceding general event and
-- agree with the first channel parts that follow it. Both SENT and
-- CastPart sample two clock calls before the general timestamp.
local function retainedCast(cast, rows, index, cutoff, ctx)
  local seen = {}
  local previous, prior = nil, adjacent(cutoff, 1)
  if index == 0 then
    if latestTime(cast.t) < prior then return false end
    prior = math.max(prior, earliestTime(cast.t))
    -- A Fishing SENT always reaches the ring. Its eviction
    -- places every surviving row after it. The first START
    -- and STOP may have left with it, leaving only repeats.
    for _, key in ipairs({ "start", "stop" }) do
      local part = cast[key]
      if part and earliestTime(part.t) <= ctx.evictedBy then seen[key] = 0 end
    end
  end
  for i = 1, #rows do
    local msg = rows[i].event
    if not timeRecorded(msg.t) or msg.t > ctx.successor.t0 or (previous and msg.t < previous) then return false end
    previous = msg.t
    prior = math.max(prior, ctx.before[i] or 0)
    if i > index and latestTime(msg.t) < prior then return false end
    local key = CHANNEL_PART[msg.e]
    if i == index or (i > index and key and not seen[key]) then
      local part = i == index and cast or cast[key]
      if not part or msg.spellID ~= part.spell or msg.name ~= part.name
        or latestTime(part.t) < prior or msg.t < part.t
        or not withinTicks(latestTime(part.t), earliestTime(msg.t), 2 * ONE_MS) then return false end
      seen[key or "sent"] = i
    end
    prior = math.max(prior, earliestTime(msg.t))
  end
  -- Require the retained sequence to cover the snapshot. A
  -- hypothetical noise filter or earlier Fishing cast is not
  -- independent evidence for a missing part.
  -- A part at the opening can belong to the new window,
  -- but only when its log records the corresponding event.
  for _, key in ipairs({ "start", "stop" }) do
    local part = cast[key]
    if part and part.t <= ctx.successor.t0 and not seen[key] and (index > 0 or earliestTime(part.t) > ctx.evictedBy)
      and not (part.t == ctx.successor.t0 and gainedAtOpening(ctx.successor, key, part, ctx.samples)) then
      return false
    end
  end
  return seen
end

-- A verdict strictly after the last window sample places
-- only the events following it outside that window. A tie
-- cannot justify discarding an earlier contradictory match.
local function verdictLimit(w, ctx, rows, limit, read)
  local last, original = latestTime(w.ev[#w.ev].t), limit
  for i, at in pairs(ctx.before) do
    if at > last then limit = math.min(limit, i - 1) end
  end
  -- A verdict proves nothing about the rows before it. Keep
  -- the original match if that entire prefix cannot be placed.
  if limit == original then return original end
  if limit > 0 and (limit > #w.ev - read or not tailMatch(w, #w.ev - limit, rows, limit)) then return original end
  -- A judgment cannot override a rejected replacement. Even
  -- an evicted SENT must agree with the next cast and its parts.
  if original == #rows and ctx.successor and session(w) == session(ctx.successor) then
    local cast = ctx.successor.cast
    if cast and cast.t >= w.ev[#w.ev].t and replacedCast(w, cast) then return original end
    for i = limit + 1, original do
      if rows[i].event.e == "UNIT_SPELLCAST_SENT" then return original end
    end
  end
  return limit
end

-- For a cast without a channel clock, the final retained
-- SENT or a matching channel part can establish replacement.
local function beforeReplacement(w, ctx, rows, required, cutoff, read)
  local successor = ctx.successor
  if #rows == 0 or not successor or session(w) ~= session(successor) or successor.ev[1].channelAge then return #rows end
  local cast = successor.cast
  if not cast or not ctx.spells[cast.spell] or cast.t < w.ev[#w.ev].t or not replacedCast(w, cast) then return #rows end
  local sent
  for i = #rows, required + 1, -1 do
    local msg = rows[i].event
    -- Only use events that always enter the general ring.
    if msg.e == "UNIT_SPELLCAST_CHANNEL_START" or msg.e == "ITEM_PUSH" or msg.e == "BAG_UPDATE_DELAYED"
      or (msg.e:sub(1, 15) == "UNIT_SPELLCAST_" and not ctx.spells[msg.spellID]) then return #rows end
    if msg.e == "UNIT_SPELLCAST_SENT" and not sent then sent = i end
  end
  if not sent and (required > 0 or earliestTime(cast.t) > ctx.evictedBy) then return #rows end
  local seen = retainedCast(cast, rows, sent or 0, cutoff, ctx)
  if not seen then return #rows end
  local limit = sent and sent - 1 or 0
  if required == 0 then return limit end
  for n = math.min(limit, #w.ev - read), required, -1 do
    if tailMatch(w, #w.ev - n, rows, n) then return n end
  end
  return #rows
end

-- A read can rejoin after the close without renewing the tail.
local function expiryFloor(w, last)
  while last > 1 and w.ev[last].e ~= "LOOT_CLOSED" do last = last - 1 end
  if last > 1 then return last, earliestTime(w.ev[last].t) + Report.WINDOW_TAIL end
end

-- Unfiled verdicts store the judgment time, which can be
-- earlier than their insertion. Probe:SettleEarly only defers
-- when catchUnitAt is within READ_SLACK + READ_EPSILON. With
-- millisecond rounding that can span two ticks, never three.
local function immediateVerdict(msg)
  if not timeRecorded(msg.t) then return false end
  local unit = msg.catchUnitAt
  if unit == nil then return true end
  if not timeRecorded(unit) then return false end
  local first, last = math.min(msg.t, unit), math.max(msg.t, unit)
  return earliestTime(last) - latestTime(first) > 0.0015 + 1e-6
end

-- After expiry, identical events can still occur. Match the
-- surviving prefix of the ring against each possible active length.
-- The unfiled verdicts occur only in the ring, sometimes delayed.
local function activeEnd(w, read, last, ring, finish, ctx)
  local cutoff
  last, cutoff = expiryFloor(w, last)
  if not last then return end
  local rows, required, previous = {}, 0, nil
  ctx.before = {}
  for i = 1, finish do
    local msg = ring[i]
    local verdict = msg.e == "CATCH_CONFIRMED" or msg.e == "CATCH_UNCONFIRMED"
    local immediate = verdict and immediateVerdict(msg)
    -- Even a delayed judgment happened before the next event.
    -- Its insertion can follow rows with later timestamps, so
    -- only immediate judgments bound earlier rows and eviction.
    if timeRecorded(msg.t) then
      if (previous and msg.t < previous and (immediate or not verdict))
        or (ctx.successor and session(w) == session(ctx.successor) and msg.t > ctx.successor.t0) then
        ctx.disordered = true
      end
      previous = math.max(previous or 0, msg.t)
      if verdict then
        ctx.before[#rows + 1] = math.max(ctx.before[#rows + 1] or 0, earliestTime(msg.t))
      end
    end
    if not verdict then
      rows[#rows + 1] = { event = msg, index = i }
      if activeSample(w, read, msg, cutoff) then required = #rows end
    elseif immediate then
      -- Verdicts occupy ring positions but never window rows.
      -- Earlier events cannot be evicted past a surviving one.
      ctx.evictedBy = math.min(ctx.evictedBy or math.huge, latestTime(msg.t))
      if latestTime(msg.t) <= cutoff or msg.t < w.ev[#w.ev].t then
        local count = #rows
        for j = #w.ev, read + 1, -1 do
          if w.ev[j].t <= msg.t then break end
          count = count + 1
        end
        ctx.active = math.max(ctx.active or 0, count)
      end
    end
  end
  -- An evicted event must precede the first surviving row,
  -- including any immediately inserted verdict before it.
  if rows[1] and timeRecorded(rows[1].event.t) then
    ctx.evictedBy = math.min(ctx.evictedBy or math.huge, latestTime(rows[1].event.t))
  else
    ctx.evictedBy = -math.huge
  end
  -- Prefer the complete alignment. The possibility of an
  -- identical later sequence alone cannot excuse a contradiction.
  local limit = #rows
  if not ctx.disordered then
    local minimum = math.max(required, ctx.active or 0)
    limit = beforeReplacement(w, ctx, rows, minimum, cutoff, read)
    -- A later judgment can place repeats even on the final
    -- window, but cannot remove a known active event.
    local earlier = verdictLimit(w, ctx, rows, limit, read)
    if earlier >= minimum then limit = earlier end
  end
  for n = math.min(limit, #w.ev - read), math.max(1, required), -1 do
    if tailMatch(w, #w.ev - n, rows, n) then return #w.ev, rows[n].index end
  end
end

-- Each matched general copy must precede subsequent immediate
-- judgments in the same login, including across unrelated rows
-- and reads with lost timestamps. Record positions before checking
-- times so an ambiguous copy discarded later cannot impose a bound.
local function placeSamples(w, first, last, ring, start, finish, through, order)
  local login = session(w)
  for i = start, finish do
    local msg = ring[i]
    if msg.e == "CATCH_CONFIRMED" or msg.e == "CATCH_UNCONFIRMED" then
      if (first <= last or i <= through) and timeRecorded(msg.t) then
        order[i] = { login = login, judgment = msg.t, immediate = immediateVerdict(msg) }
      end
    elseif first <= last then
      -- The caller matched the event sequence. A damaged field
      -- disqualifies the ring time in paired(), not this position.
      order[i] = { login = login, event = w.ev[first] }
      first = first + 1
    end
  end
end

local function checkJudgments(sample, order, count)
  sample.before, sample.start = {}, {}
  local login, prior, judgment = nil, 0, 0
  for i = 1, count do
    -- The cast timestamp precedes both copies of Log. Keep
    -- checking it even when a preceding window also logged it.
    local priorLogin, earlier = login, prior
    local clock = order.clocks[i]
    if clock and not order[i] and not order.cast[i] and not order.shifted[clock.opening] then
      if login ~= clock.login then login, prior, judgment = clock.login, 0, 0 end
      if clock.t < math.max(prior, judgment) then sample.outOfOrder = true end
      prior = math.max(prior, clock.t)
    end
    local snapshot = order.cast[i]
    if snapshot and not order.shifted[snapshot.opening] then
      if login ~= snapshot.login then login, prior, judgment = snapshot.login, 0, 0 end
      local at, logged = snapshot.part.t, snapshot.logged
      if at < math.max(prior, judgment, snapshot.previous or 0)
        or (timeRecorded(logged) and (logged < at
          or not withinTicks(latestTime(at), earliestTime(logged), 2 * ONE_MS))) then sample.outOfOrder = true end
      if snapshot.start then
        -- START records lastChannel before CastPart. A later
        -- START can move this clock forward but never back.
        sample.start[snapshot.opening] = earliestTime(math.max(prior, judgment, snapshot.previous or 0))
      end
      prior = math.max(prior, timeRecorded(snapshot.logged) and snapshot.logged or snapshot.part.t)
    end
    local row = order[i]
    if row then
      if login ~= row.login then login, prior, judgment = row.login, 0, 0 end
      if row.judgment then
        if row.immediate and row.judgment < math.max(prior, judgment) then sample.outOfOrder = true end
        -- Even if filed later, this judgment precedes following events.
        judgment = math.max(judgment, row.judgment)
      elseif not order.shifted[row.event] then
        -- Losing a timestamp leaves the position intact. Log
        -- is still a lower bound on its matching general copy.
        -- A cast can also be one of this window's events. Its
        -- own ring time only bounds the next event, never itself.
        sample.before[row.event] = math.max(priorLogin == login and earlier or 0, judgment)
        prior = math.max(prior, sample[row.event] or row.event.t)
      end
    end
  end
  return sample
end

-- The first retained event can be a close. Match the surviving
-- interval backwards from the next read or the end of the window.
local function remainingCloses(w, read, last, ring, finish, sample, ctx)
  local through, final = finish, last
  -- Identical messages can straddle timeout. That interval
  -- does not have a known endpoint for reverse matching.
  if last == #w.ev and w.ended == "timeout" then return end
  if last == #w.ev and w.ended == "tail" then
    last, finish = activeEnd(w, read, last, ring, finish, ctx)
    if not last then return end
  end
  local pending = {}
  for i = finish, 1, -1 do
    local msg = ring[i]
    if msg.e ~= "CATCH_CONFIRMED" and msg.e ~= "CATCH_UNCONFIRMED" then
      if last <= read or w.ev[last].e ~= msg.e then return end
      if paired(w.ev[last], msg) then pending[w.ev[last]] = msg.t end
      last = last - 1
    end
  end
  for e, t in pairs(pending) do sample[e] = t end
  placeSamples(w, last + 1, final, ring, 1, through, through, ctx.order)
end

local function throughUntimed(ring, finish, limit)
  -- The last timed row before the reset may not be the final
  -- handler. Include untimed rows and deferred judgments when
  -- looking for a possible surviving suffix.
  while finish < limit do
    local row = ring[finish + 1]
    local verdict = row.e == "CATCH_CONFIRMED" or row.e == "CATCH_UNCONFIRMED"
    if timeRecorded(row.t) and (not verdict or immediateVerdict(row)) then break end
    finish = finish + 1
  end
  return finish
end

local RECEIPT_CAP = 30 -- Probe.MAX_RECEIPTS

-- Legacy captures could pause without a marker. A hidden SENT
-- sets sentSinceRead, so a repeat can follow it only after a
-- close. That cast must have been replaced before the next
-- snapshot, and the opening cast can no longer gain a part.
local function silentFishingThrough(w, successor, history)
  if not successor or w.closes == 0 then return 0 end
  local last, closed = 0, nil
  for i, e in ipairs(w.ev) do
    if e.e == "UNIT_SPELLCAST_SENT" then last = i end
    -- A silent replacement can follow this event in the
    -- same millisecond, including after a non-Fishing SENT.
    if history.renewal[e] then last = i + 1 end
    if e.e == "LOOT_CLOSED" then closed = e.t end
  end
  if closed and w.ended == "tail" and successor.cast
    and latestTime(successor.cast.t) > earliestTime(closed) + Report.WINDOW_TAIL then
    return #w.ev + 1
  end
  return last
end

-- Probe:OnLoot can record a catch on a plain fishing read or
-- infer one from its first source and the last SENT. A repeat
-- after a close can follow a new cast in the same window.
local function requestReads(w, spells, successor, expires, history)
  local through = silentFishingThrough(w, successor, history)
  local closed, hidden, closeAt = false, false, 0
  local reads, sent = {}, w.cast
  local fishing = sent and spells[sent.spell]
  -- Expire compares now to lastLootAt + WINDOW_TIMEOUT. Invert
  -- the rounded addition at the latest feasible expiry of this
  -- match. Every request must precede or coincide with that read.
  local by = expires and adjacent(previousTick(adjacent(expires, 1), Report.WINDOW_TIMEOUT, true), -1) or math.huge
  for i, e in ipairs(w.ev) do
    if e.e == "UNIT_SPELLCAST_SENT" then
      sent, fishing, hidden = e, spells[e.spellID], false
    elseif e.e == "LOOT_CLOSED" then
      closed = true
      closeAt = history.closeAt[e] or 0
    elseif lootRead(e.e) then
      if i >= through then hidden = nil end
      if closed and i < through and not channelAfter(w.cast, e.t) then hidden = e end
      closed = false
      local previous = i == 1 and w.t0 or w.ev[i - 1].t
      local low = math.max(closeAt, earliestTime(previous), previousTick(earliestTime(e.t)))
      local bound = history.requestBounds[e]
      local high = math.min(by, latestTime(i == 1 and w.t0 or e.t), bound.high)
      -- Timeout bounds the read itself even when the cast is
      -- too old to make that read an item request.
      bound.readBy = high
      low = math.max(low, bound.low, history.openAfter[w] or 0)
      local slot, required = e.slots[1], e.isFishing == true
      if not required then
        -- A hidden cast at a rejoin is at most two seconds old.
        if not slot or slot.srcKind ~= "GameObject" or not (fishing or hidden) then
          high = -1
        elseif not hidden then
          -- An inferred read right on the thirty-second boundary
          -- can be eligible without necessarily starting the guard.
          local earliest = earliestTime(sent.t)
          if sent ~= w.cast then earliest = previousTick(earliest) end
          required = high - earliest <= Report.CAST_SECONDS
          high = math.min(high, repeatDeadline(latestTime(sent.t), Report.CAST_SECONDS))
        end
      end
      -- Later observations can narrow START after this read
      -- was saved. A request inferred from SENT has an earlier
      -- deadline than a plain read, even if it is the only one.
      local age, clock = e.channelAge, bound.clock
      if age and low <= high then
        local limits = { lower = clock.lower, minimum = bound.minimum }
        low = earliestReading(low, high, age, limits, history.synthetic)
        high = latestReading(low, high, age, clock, history.synthetic)
        local youngest = math.max(ageEndpoint(age, -1, history.synthetic), bound.minimum and bound.minimum.value or 0)
        if high - clock.lower < youngest
          or low - (clock.gapEnd or clock.upper) > ageEndpoint(age, 1, history.synthetic) then high = -1 end
      end
      if low <= high then
        reads[i] = { low = low, high = high, cast = history.origin[sent] or sent, required = required,
          inferred = e.isFishing ~= true and (hidden or sent) or nil }
        if e.isFishing ~= true and not hidden then reads[i].inferFrom = reads[i].cast end
        if hidden and fishing and e.isFishing ~= true then
          local earliest = earliestTime(sent.t)
          if sent ~= w.cast then earliest = previousTick(earliest) end
          reads[i].expires = repeatDeadline(earliest, Report.CAST_SECONDS)
          reads[i].latest = repeatDeadline(latestTime(sent.t), Report.CAST_SECONDS)
        end
      end
    end
  end
  return reads
end

-- Legacy capture could miss a replacement SENT in the same
-- millisecond. The old snapshot cannot gain a later channel part
-- after that. A read after SENT would also split the window unless
-- a close let the first such read rejoin it.
local function possibleRenewal(w, at, lastSent, history)
  if not lastSent and channelAfter(w.cast, at) then return end
  -- Keep the last position before a rejoin as well as all
  -- positions after the final read. Later requests still count.
  local before, after, closed
  for _, e in ipairs(w.ev) do
    if e == lastSent then
      before, after = nil, nil
    elseif e.e == "LOOT_CLOSED" then
      closed = true
    elseif lootRead(e.e) then
      if closed then before = after or before end
      after, closed = nil, false
    end
    if (history.sample[e] or e.t) <= at and (history.closeAt[e] or 0) <= latestTime(at) then after = e end
  end
  return after or before
end

-- Earlier windows can leave pending item callbacks, but a new
-- window does not itself reset the two-second guard. A close does.
local function requestHistory(w, period)
  local events, reads, timed = {}, {}, {}
  local inherited, anyReply, block, elapsed = true, false, 0, 0
  local reset, channel, gap, resetIn, resetCast, delayBy
  for k, record in ipairs(period.windows) do
    local inside
    if session(record) == session(w) then
      if s(record.id):match("%.1$") then inherited = false end
      if not period.history.origin[record.cast] then elapsed = 0 end
      local split = period.history.split[record]
      local tail = record.ended == "tail" and period.history.lastClose[record]
      local renewal
      local current = period.history.origin[record.cast] or record.cast
      local expires = record == w and period.expires or period.deadlines[record]
      local eligible = requestReads(record, period.spells, period.windows[k + 1], expires, period.history)
      -- A repeat that rejoined after a close happened within two
      -- seconds of opening. Even the earliest two reads before that
      -- close cannot be independent unless separated by a close.
      local rejoin, closed
      for i, e in ipairs(record.ev) do
        if e.e == "LOOT_CLOSED" then
          closed = true
        elseif closed and lootRead(e.e) then
          rejoin, closed = i, false
        end
      end
      for i, e in ipairs(record.ev) do
        if lootRead(e.e) then
          local bound = period.history.requestBounds[e]
          bound.window, bound.request = k, eligible[i]
          timed[#timed + 1] = e
        end
        if e.e == "LOOT_CLOSED" then
          block = block + 1
          if e == tail then inside = Report.WINDOW_TAIL end
          reset, gap = math.max(earliestTime(e.t), period.history.closeAt[e] or 0), nil
          resetIn, resetCast, delayBy = record, current, nil
        elseif e.e == "UNIT_SPELLCAST_CHANNEL_START" then
          channel = e
        elseif e.e == "UNIT_SPELLCAST_SENT" then
          elapsed, inside, current = 0, nil, e
        elseif e.e == "GET_ITEM_INFO_RECEIVED" then
          events[#events + 1], anyReply = e, true
        elseif eligible[i] then
          events[#events + 1] = e
          if renewal then eligible[i].cast = renewal end
          local bound = period.history.requestBounds[e]
          eligible[i].clock, eligible[i].minimum = bound.clock, bound.minimum
          eligible[i].bounds = period.history.requestBounds
          -- A split copies the same visible SENT. A silent cast
          -- at a rejoin still has its own distinct identity.
          if eligible[i].inferFrom then eligible[i].inferred = eligible[i].cast end
          eligible[i].block, eligible[i].reset, eligible[i].channel = block, reset, channel
          eligible[i].gap = gap
          eligible[i].resetIn, eligible[i].resetCast, eligible[i].delayBy = resetIn, resetCast, delayBy
          if rejoin and i < rejoin then eligible[i].joined = record end
          eligible[i].elapsed, eligible[i].inside = elapsed, split and i > 1 and Report.SAME_WINDOW_SECONDS or inside
          reads[#events] = eligible[i]
        end
        if period.history.renewal[e] then
          renewal, elapsed, inside = period.history.renewal[e], 0, nil
          current = renewal
        end
      end
      if split then
        elapsed = elapsed + Report.SAME_WINDOW_SECONDS
        delayBy = latestTime(period.windows[k + 1].t0)
      end
      if inside then elapsed = elapsed + inside end
    end
    if record == w then break end
    -- After expiry a close while paused can reset the guard
    -- without appending to either log. A source change ending
    -- the record as "next" leaves no such gap.
    if record.ended == "tail" and reset then
      -- Expire runs before the handler. An unlogged close
      -- cannot interrupt its last Log, even past the deadline.
      local final = record.ev[#record.ev]
      local logged = math.max(final.t, period.history.sample[final] or 0)
      gap = math.max(adjacent(reset + Report.WINDOW_TAIL, 1), earliestTime(logged))
      local close = period.history.lastClose[record]
      -- A SENT after this close cleared the tail's contribution.
      delayBy = inside and nextTick(latestTime(close.t), 2 * ONE_MS) + Report.WINDOW_TAIL
    elseif record.ended == "timeout" then
      block, reset, channel, gap = block + 1, nil, nil, nil
      resetIn, resetCast, delayBy = nil, nil, nil
    end
  end
  -- Every later channel start must be at least as late as
  -- this one. Bound a possible restart by later read times
  -- even when the request search skips those reads.
  local latest, deadline, split = math.huge, math.huge, {}
  for i = #timed, 1, -1 do
    local e = timed[i]
    local bound = period.history.requestBounds[e]
    -- The first intervening START followed this read and all
    -- earlier ones, including reads without a channel. A later
    -- timeout can put that START before its original ceiling.
    if bound.beforeStart then deadline = math.min(deadline, bound.beforeStart.upper, latest) end
    bound.readBy = math.min(bound.readBy, deadline)
    if bound.request then bound.request.high = math.min(bound.request.high, deadline) end
    if e.channelAge then
      latest = math.min(latest, channelBound(bound.readBy, ageEndpoint(e.channelAge, -1, period.synthetic), true))
      bound.startBy = latest
    end
    -- A later window can split on this same channel even
    -- without a second request between two closes.
    if bound.following then split[bound.clock] = e end
    bound.split = split[bound.clock]
  end
  return events, reads, inherited, anyReply
end

-- Each requested ID can be consumed once until requested again.
-- Reserve the current request for a named reply. At renewal the
-- old request expires, so use it for the earliest anonymous reply
-- during its lifetime. Requests still open at the end expire last.
local function requestsCover(events, reads, replies, unknown, inherited)
  -- A prior read in this login can have left a request even
  -- across a capture clear. It can only be consumed once.
  local pending, missing = {}, {}
  local function available(id)
    return pending[id] or (inherited and pending[id] == nil)
  end
  local function consume(start)
    for i, at in ipairs(missing) do
      if at > start then table.remove(missing, i) return end
    end
  end
  for i, e in ipairs(events) do
    if reads[i] then
      for _, slot in ipairs(e.slots) do
        local id = slot.itemID
        if positiveInteger(id) then
          if pending[id] then consume(pending[id]) end
          pending[id] = i
        end
      end
    elseif e.e == "GET_ITEM_INFO_RECEIVED" then
      if positiveInteger(e.itemID) then
        if not available(e.itemID) then return false end
        pending[e.itemID] = false
      else
        missing[#missing + 1] = i
      end
    end
  end
  for id in pairs(replies) do
    if not available(id) then return false end
    pending[id] = nil
  end
  if inherited then return true end
  for _, start in pairs(pending) do
    if start then
      local remaining = #missing
      consume(start)
      if #missing == remaining then unknown = unknown - 1 end
    end
  end
  return #missing == 0 and unknown <= 0
end

-- Ages on an uninterrupted channel share one clock. Reuse the
-- exact interval comparison without changing the scoring clock.
local function requestIntervalFits(events, reads, i, j, limit, synthetic, split, chain, ties)
  local a, b = reads[i], reads[j]
  if b.high - a.low <= limit then return false end
  local first, last = events[i], events[j]
  if not last.channelAge then return true end
  local youngest = ageEndpoint(last.channelAge, -1, synthetic)
  -- A paused START can replace even a channel of the same spell.
  local latest = math.min(b.bounds[last].startBy, channelBound(b.high, youngest, true))
  -- The later read must also fit after the guard at this
  -- latest possible START. Compare by the original subtraction.
  local soonest = math.max(b.low, adjacent(repeatDeadline(a.low, limit), 1))
  if soonest - latest > ageEndpoint(last.channelAge, 1, synthetic) then return false end
  -- A recorded START must follow the preceding request even
  -- when a still earlier guard moved that request forward.
  if a.channel ~= b.channel or not first.channelAge then
    return latest >= math.max(a.low, earliestTime(first.t))
  end
  if latest >= earliestTime(first.t) then return true end
  local lower = channelBound(a.low, ageEndpoint(first.channelAge, 1, synthetic), false)
  -- Any read on this clock can rule out a halfway tie. Do not
  -- let a tentative request write back into the window checks.
  if a.clock == b.clock then lower = math.max(lower, a.clock.lower) end
  local clock = { lower = lower, minimum = a.minimum }
  local earliestRead = earliestReading(a.low, a.high, first.channelAge, clock, synthetic)
  -- A later read can move START forward after the request
  -- bounds were saved. Both requests still have to fit.
  if lower > latest or b.high - earliestRead <= limit then return false end
  -- A close resets the guard, but the same START still has to
  -- explain every forced halfway rounding on this channel.
  local priorTie = ties and ties[a.clock]
  if a.clock == b.clock then
    clock.odd, clock.tie = a.clock.odd, a.clock.tie or (priorTie and priorTie.tie)
    if priorTie then
      -- A close cannot make the next request younger than the
      -- preceding one. A mandatory split may raise its age again.
      clock.selected = priorTie.minimum
      local window = a.bounds[first].window
      local entry = priorTie.following
      while entry and entry.window <= window do
        clock.selected, entry = entry.minimum, entry.next
      end
    end
  end
  local fits = intervalFits(first, last, earliestRead, limit, { clock = clock, synthetic = synthetic, chain = chain }, split)
  if ties and a.clock == b.clock then
    -- A close resets the request guard, but cannot erase the
    -- elapsed time required to split this window. Follow those
    -- intervals on a copy so other request choices stay independent.
    local bound = b.bounds[last]
    local minimum, following = clock.nextMinimum, {}
    local cache = priorTie and priorTie.cache or {}
    local checked = cache[lower] or {}
    -- If the window rejoined after a close, this earlier
    -- request also had to fit within two seconds of opening.
    -- A source change may have separated the opening from
    -- the request that started the guard on the same channel.
    local start = b.joined and b.joined.ev[1]
    if fits and start and start.channelAge and b.bounds[start].clock == b.clock then
      local age = clockAge(start.channelAge, 1, { clock = clock, synthetic = synthetic })
      local extra, included = ageError(age, 1, latestTime(start.t), clock)
      local span = Report.SAME_WINDOW_SECONDS
      local deadline = age + span
      local error = math.min(age, span) - (deadline - math.max(age, span))
      local at = b.bounds[start].low
      local midpoint = (adjacent(span, 1) - span) / 2
      if adjacent(at, 1) - at > midpoint then midpoint = 0 end
      local margin = (deadline - minimum.sum) + minimum.slack + error + extra + midpoint
      fits = margin > 0 or (margin == 0 and included and minimum.edge ~= false)
    end
    if fits and bound.split then
      local tail = { sum = chain.sum, slack = chain.slack, edge = chain.edge }
      local history = { clock = clock, synthetic = synthetic, chain = tail }
      local read, cursor = last, following
      while fits and bound.split do
        local opening = bound.split
        if opening ~= read then
          -- A source change can introduce a later opening
          -- before the next forced split. Its age cannot fall.
          history.chain = {}
          clock.selected = clock.nextMinimum
        else
          clock.selected = nil
        end
        local before = b.bounds[opening]
        clock.minimum = before.minimum
        -- This suffix already passed the window checks. Replay
        -- only while our lower bound or alignment can tighten it.
        local age = clockAge(opening.channelAge, -1, history)
        local slack = ageError(age, -1, latestTime(opening.t), clock)
        local old = clock.nextMinimum
        local independent = (age - old.sum) + old.slack > slack
        if independent then
          if clock.tie == b.clock.tie and clock.lower == b.clock.lower then break end
          -- A request can force a different alignment. Reuse its
          -- checked tail only after the incoming minimum has lost
          -- all influence, on the same clock and in this pass.
          local saved = checked[opening]
          if saved and saved.tie == clock.tie then
            cursor.next = saved
            break
          end
        end
        clock.nextMinimum = nil
        read = before.following
        fits = intervalFits(opening, read, before.low, before.span, history, true)
        bound = b.bounds[read]
        if fits then
          cursor.next = { window = bound.window, minimum = clock.nextMinimum }
          cursor = cursor.next
          -- A failed interval ends this pass immediately.
          if independent and clock.tie then
            cursor.tie = clock.tie
            cache[lower] = checked
            checked[opening] = cursor
          end
        end
      end
    end
    if not fits and priorTie then
      for _, index in ipairs(priorTie) do chain[#chain + 1] = index end
      chain.forced = priorTie.forced
    elseif fits then
      local shared = priorTie or {}
      shared.minimum, shared.following, shared.cache = minimum, following.next, cache
      shared.tie = clock.tie
      if shared[#shared] ~= i then shared[#shared + 1] = i end
      shared[#shared + 1] = j
      if clock.tie and not shared.forced then
        shared.forced = {}
        for k, index in ipairs(shared) do shared.forced[k] = index end
      end
      -- Forget earlier requests only once the later read's
      -- own earliest age is strictly beyond the carried bound.
      -- Two separated requests can still constrain the next one.
      local ages = { clock = { lower = lower }, synthetic = synthetic }
      local earliest = clockAge(last.channelAge, -1, ages)
      local slack = ageError(earliest, -1, latestTime(last.t), ages.clock)
      if (earliest - chain.sum) + chain.slack > slack then
        shared = { j, tie = shared.tie, forced = shared.forced, cache = cache }
        chain = {}
      end
      ties[a.clock] = shared
    end
  end
  return fits, chain
end

-- The channel can rule out a time that fits the event logs.
local function selectedChannelsFit(events, reads, all, synthetic, through, fixed, isolated, seeds)
  local previous, chain
  local ties = fixed or seeds or {}
  for i = 1, through or #events do
    if reads[i] then
      local current = all[i]
      local prior = previous and all[previous].block == current.block and previous
      if prior and current.gap == all[prior].gap then
        local fits
        chain = chain or { prior }
        fits, chain = requestIntervalFits(events, reads, prior, i, 2, synthetic, true, chain, ties)
        if chain then chain[#chain + 1] = i end
        if not fits then
          -- Retry the earlier requests which forced a tie only
          -- if the later conflict needs their alignment. A
          -- contradiction on its own survives those retries.
          if chain and chain.forced and not isolated then
            local subset = {}
            for _, index in ipairs(chain) do subset[index] = reads[index] end
            if selectedChannelsFit(events, subset, all, synthetic, i, {}, true) then
              for _, index in ipairs(chain.forced) do chain[#chain + 1] = index end
            end
          end
          return false, i, prior, chain
        end
      else
        chain = nil
      end
      previous = i
    end
  end
  -- A later request can establish how the very first age
  -- rounded. Recheck each affected channel with that alignment
  -- from the outset, keeping the requests that forced it.
  if not fixed then
    local known = {}
    for clock, shared in pairs(ties) do
      if shared.tie and not clock.tie then
        known[clock] = { tie = shared.tie, forced = shared.forced }
      end
    end
    if next(known) then return selectedChannelsFit(events, reads, all, synthetic, through, known) end
  end
  return true, ties
end

-- Count strict seconds from the same SENT. Mandatory splits
-- start at opening and tails at the last close. Either can span
-- guard intervals already selected, even across a later rejoin.
local function castConflict(sequence, reads, i, r, hidden)
  if not r.cast then return end
  local previous = sequence.previous
  sequence.previous = i
  local span = hidden or 0
  if not previous or r.cast ~= reads[previous].cast then
    sequence.elapsed, sequence.overlap, sequence.involved = r.elapsed, 0, {}
  elseif r.elapsed > reads[previous].elapsed then
    sequence.elapsed = sequence.elapsed + r.elapsed - reads[previous].elapsed - sequence.overlap
    sequence.overlap = 0
  elseif r.block == reads[previous].block and r.gap == reads[previous].gap and sequence.elapsed < Report.CAST_SECONDS then
    span = math.max(span, 2)
  end
  if span > 0 and sequence.elapsed < Report.CAST_SECONDS then
    sequence.elapsed = sequence.elapsed + span
    if r.inside then sequence.overlap = math.min(r.inside, sequence.overlap + span) end
    -- At most fifteen guard intervals are needed for proof.
    local involved = sequence.involved
    if previous and involved[#involved] ~= previous then involved[#involved + 1] = previous end
    involved[#involved + 1] = i
  end
  if r.inferFrom and sequence.elapsed >= Report.CAST_SECONDS then
    -- Even an isolated inference can itself be skipped.
    local involved = sequence.involved
    if involved[#involved] ~= i then involved[#involved + 1] = i end
    return involved
  end
end

-- Even an empty fishing read activates Probe:OnLoot's guard.
local function skippedReadsFit(events, reads, all, replaced, synthetic)
  local function afterGuard(at) return adjacent(repeatDeadline(at, 2), 1) end

  -- Probe tests read - start <= 2. Near a change in clock
  -- precision, adding two to start can round the other way.
  local function firstCovering(at)
    if at <= 2 then return 0 end
    local low, high = 0, at
    while true do
      local mid = low + (high - low) / 2
      if mid == low or mid == high then return high end
      if at - mid <= 2 then high = mid else low = mid end
    end
  end

  -- A guard can overlap a mandatory wait, but earlier requests
  -- may already have consumed some or all of that wait.
  local function unused(sequence, r)
    if not r.delayBy then return 0 end
    local prior = reads[sequence.previous]
    local delay = r.elapsed
    if prior and prior.cast == r.cast then delay = delay - prior.elapsed - sequence.overlap end
    return math.max(0, math.min(delay, r.gap and Report.WINDOW_TAIL or Report.SAME_WINDOW_SECONDS))
  end

  -- Each interval describes possible start times for the active
  -- guard. Its span includes the wait for this guard to expire.
  -- For a skipped read the same guard can continue, or a new
  -- activation must fit between expiry and the read.
  local function suppress(sequence, guards, mid, reset)
    mid.coverFrom = mid.coverFrom or firstCovering(mid.low)
    local first, credit = mid.coverFrom, unused(sequence, mid)
    local nextGuards, starts = {}, {}
    -- All new intervals end at this read. Keep the earliest for
    -- each cost, since a later start can spend less cast time.
    local function add(low, span)
      if low > mid.high then return end
      -- More time than the whole cast plus any overlap cannot
      -- rescue an inference, even if a later tail intervenes.
      span = math.min(span, Report.CAST_SECONDS + Report.WINDOW_TAIL)
      if not starts[span] or low < starts[span] then starts[span] = low end
    end
    if reset then
      local low = math.max(first, reset)
      -- A hidden close after expiry starts a new guard outside
      -- the counted tail. Otherwise it may predate the SENT.
      local same = mid.cast and mid.resetCast == mid.cast
      if reset == mid.gap and guards[1] and guards[1].cast == mid.cast then same = true end
      local span = same and 2 or 0
      if same and (reset == mid.gap or (mid.delayBy and low > mid.delayBy)) then span = span + credit end
      add(low, span)
    end
    for _, g in ipairs(guards) do
      local low, high = math.max(first, g.low), math.min(g.high, mid.high)
      local same = g.cast == mid.cast
      if low <= high then
        nextGuards[#nextGuards + 1] = { low = low, high = high, span = same and g.span or 0, cast = mid.cast }
      end
      local after = math.max(first, afterGuard(g.low))
      local span = same and g.span + 2 or 0
      if same and mid.delayBy and after > mid.delayBy then span = math.max(span, credit + 2) end
      add(after, span)
    end
    for span, low in pairs(starts) do
      nextGuards[#nextGuards + 1] = { low = low, high = mid.high, span = span, cast = mid.cast }
    end
    return nextGuards
  end

  -- An inference at the end of the thirty-second interval
  -- also establishes eligibility for earlier object reads
  -- using that same SENT, even if the clock rounded to a tie.
  local inferred, required = {}, {}
  -- Only a close allows a silent cast and a rejoin. A fresh
  -- Fishing cast would cover the whole close tail, but the saved
  -- cast could supply a request and then expire during that tail.
  local original, retained = {}, {}
  for i = 1, #events do
    local read = reads[i]
    if read and read.inferred and not read.inferFrom then
      if read.latest and read.low <= read.latest and read.block < (replaced[read.cast] or math.huge) then
        original[read.inferred], retained[read.cast] = i, i
      else
        inferred[read.inferred] = i
      end
    end
  end
  for i = #events, 1, -1 do
    local r = all[i]
    if r then
      if r.inferred and reads[i] then inferred[r.inferred] = i end
      required[i] = r.required or inferred[r.inferred]
      -- Using the original cast at a later rejoin also preserves
      -- its eligibility at every preceding object read.
      local later = (r.latest or r.inferFrom) and retained[r.cast]
      if later and i < later and not required[i] then required[i] = later end
      local earlier = original[r.inferred]
      if earlier and not required[i] and r.high <= math.max(r.expires, reads[earlier].low) then
        required[i] = earlier
      end
    end
  end
  local fits, latest, prior, chain = selectedChannelsFit(events, reads, all, synthetic)
  if not fits then
    local rejected = chain or (prior and { prior, latest } or { latest })
    return nil, rejected
  end
  -- Keep activation times paired with their own cast duration.
  -- After a visible activation only the earliest start for each
  -- duration and overlap matters. A later guard with that same
  -- cost can only narrow the remaining choices.
  local function activate(paths, i, r, reset)
    local nextPaths, byCost, rejected = {}, {}, {}
    local at, constrained = reads[i].low, false
    local function attempt(previous, low, span)
      if low > r.high then return end
      local sequence = { previous = previous.previous, elapsed = previous.elapsed, overlap = previous.overlap }
      if previous.involved then sequence.involved = { unpack(previous.involved) } end
      local conflict = castConflict(sequence, reads, i, r, span)
      if conflict then
        for _, index in ipairs(conflict) do rejected[#rejected + 1] = index end
        return
      end
      -- Durations at or beyond the limit all rule out inference.
      local cost = math.min(sequence.elapsed or 0, Report.CAST_SECONDS)
      local overlap = sequence.overlap or 0
      byCost[cost] = byCost[cost] or {}
      local best = byCost[cost][overlap]
      if best then
        best.low = math.min(best.low, low)
      else
        local guard = { low = low, high = r.high, span = 2, cast = r.cast }
        byCost[cost][overlap] = guard
        nextPaths[#nextPaths + 1] = { sequence = sequence, guards = { guard } }
      end
    end
    for _, path in ipairs(paths) do
      if reset then
        attempt(path.sequence, at, 0)
      else
        local credit = unused(path.sequence, r)
        for _, g in ipairs(path.guards) do
          local after = afterGuard(g.low)
          if after > at then constrained = true end
          local span = g.cast == r.cast and math.max(0, g.span - credit) or 0
          attempt(path.sequence, math.max(at, after), span)
        end
      end
    end
    return nextPaths, constrained, rejected
  end

  -- Retry only activations that constrained a rejected path.
  local paths = { { sequence = {}, guards = {} } }
  local last, anchors = nil, {}
  for i = 1, #events do
    local r = all[i]
    if r and (reads[i] or required[i]) then
      local reset, closed
      if not last or r.block ~= last.block then
        closed, reset = true, r.reset or 0
      elseif r.gap ~= last.gap then
        reset = r.gap
      end
      if reads[i] then
        -- Two activations following a close inside this window
        -- would force its final rejoin past the two-second limit.
        if not reset and r.joined and r.resetIn == r.joined then
          anchors[#anchors + 1] = i
          return nil, anchors
        end
        local constrained, rejected
        paths, constrained, rejected = activate(paths, i, r, reset)
        if not constrained then anchors = {} end
        anchors[#anchors + 1] = i
        if #paths == 0 then
          if #rejected > 0 then return nil, nil, rejected end
          return nil, anchors
        end
      else
        -- Dropping the inference that forced this read can let
        -- both object reads fall after the cast expired.
        if not r.required then anchors[#anchors + 1] = required[i] end
        local kept = {}
        for _, path in ipairs(paths) do
          path.guards = suppress(path.sequence, closed and {} or path.guards, r, reset)
          if #path.guards > 0 then kept[#kept + 1] = path end
        end
        if #kept == 0 then return nil, anchors end
        paths = kept
      end
      last = r
    end
  end
  return true
end

-- A first window cannot inherit requests. On a timeout there was
-- no close to reset the two-second duplicate guard. A silent pause
-- may have primed it before the first read. Keep both explanations
-- when the preceding replies do not tell us which read was used.
local function repliesFit(w, replies, unknown, period)
  period.spells = period.spells or fishingSpells()
  local events, all, inherited, active = requestHistory(w, period)
  if not active and unknown == 0 and not next(replies) then return true end
  -- Each suffix starts a new history, even when its first
  -- check rejects it. All suffixes share the window limit.
  period.remaining = period.remaining or Report.REQUEST_LIMIT
  local function takeStep()
    if period.remaining == 0 then
      period.unresolved, period.history.unresolved = true, true
      return false
    end
    period.remaining = period.remaining - 1
    return true
  end
  if not takeStep() then return true end
  -- The complete set is also the first search state. A reply
  -- with no pending request already rules it out, without any
  -- passes over unrelated choices.
  if not requestsCover(events, all, replies, unknown, inherited) then return false end
  -- A named reply with only one candidate since the previous
  -- reply requires that request in every branch. Check those
  -- ages before enumerating unrelated earlier guard choices.
  local sources, necessary, alternatives = {}, {}, {}
  -- Different items can share a request. Two replies for
  -- the same item need distinct activations, even when the
  -- reads on either side of a reply have identical timing.
  local claimed, group, owners = {}, {}, {}
  -- Index by timing group so each pass visits at most the
  -- original reads for this reply, even with many candidates.
  local function compatible(choices, i)
    if not owners[i] then return true end
    for read in pairs(choices.rows[i]) do
      if owners[i][read] then return true end
    end
    return false
  end
  local function claim(id, i, choices)
    claimed[id] = claimed[id] or {}
    if claimed[id][i] then return false end
    -- Only one read in this group can activate. It has to list
    -- every item attributed to this instant, before its reply.
    local common = {}
    for read in pairs(choices.rows[i]) do
      if not owners[i] or owners[i][read] then common[read] = true end
    end
    if not next(common) then return false end
    owners[i] = common
    claimed[id][i], necessary[i] = true, all[i]
    return true
  end
  local function requireSource(id)
    local choices = sources[id]
    if choices and #choices == 1 then
      if not claim(id, choices[1], choices) then return false end
    elseif choices and #choices > 1 then
      choices.id = id
      alternatives[#alternatives + 1] = choices
    end
    sources[id] = { rows = {} }
    return true
  end
  -- Adjacent candidates with identical timing on one channel
  -- cannot both activate. For the age check alone, their common
  -- bounds are enough even if the actual item owner is unknown.
  -- requestsCover still checks each candidate's own items.
  local representative
  for i, event in ipairs(events) do
    if all[i] then
      local first, current = all[representative], all[i]
      if not first or first.block ~= current.block or first.gap ~= current.gap or first.clock ~= current.clock
        or first.high ~= current.high or first.low > current.low or not event.channelAge
        or events[representative].t ~= event.t or events[representative].channelAge ~= event.channelAge then
        representative = i
      end
      group[i] = representative
      for _, slot in ipairs(event.slots) do
        local id = slot.itemID
        if positiveInteger(id) then
          local choices = sources[id]
          if not choices and not inherited then
            choices = { rows = {} }
            sources[id] = choices
          end
          if choices then
            local rows = choices.rows[representative]
            if not rows then
              rows = {}
              choices.rows[representative] = rows
              choices[#choices + 1] = representative
            end
            rows[i] = true
          end
        end
      end
    elseif positiveInteger(event.itemID) then
      -- A reply consumes this item's sources. It does not
      -- separate equal readings for the other pending items.
      if not requireSource(event.itemID) then return false end
    end
  end
  for id in pairs(replies) do
    if not requireSource(id) then return false end
  end
  local possibleAges, forced = selectedChannelsFit(events, necessary, all, period.synthetic)
  if not possibleAges then return false end
  -- A required neighbour can exclude all but one candidate.
  -- Each pass either establishes another required read or ends.
  local function separate(i, j)
    if not i or not j or all[i].block ~= all[j].block or all[i].gap ~= all[j].gap then return true end
    return requestIntervalFits(events, all, i, j, 2, period.synthetic, true)
  end
  local function neighbours()
    local before, after, prior, following = {}, {}
    for i = 1, #events do
      before[i] = prior
      if necessary[i] then prior = i end
      local j = #events + 1 - i
      after[j] = following
      if necessary[j] then following = j end
    end
    return before, after
  end
  -- Without a required neighbour no candidate can be excluded.
  -- The initial step already covers the first look at this
  -- history. Only a new requirement can justify another pass.
  local initialPass = true
  while #alternatives > 0 and next(necessary) do
    if not initialPass and not takeStep() then return true end
    initialPass = false
    local before, after = neighbours()
    local added = false
    for n = #alternatives, 1, -1 do
      local choices, only = alternatives[n], nil
      local used = claimed[choices.id]
      for _, i in ipairs(choices) do
        if not (used and used[i]) and compatible(choices, i)
          and separate(before[i], i) and separate(i, after[i]) then
          if only then only = false; break end
          only = i
        end
      end
      if only == nil then return false end
      if only then
        if not claim(choices.id, only, choices) then return false end
        added = true
        alternatives[n] = alternatives[#alternatives]
        alternatives[#alternatives] = nil
      end
    end
    if not added then break end
    possibleAges, forced = selectedChannelsFit(events, necessary, all, period.synthetic)
    if not possibleAges then return false end
  end
  local reads, chosen, replaced = {}, {}, {}
  -- Keep excluded reads in all for the guard and evidence.
  -- Searching them again can spend the entire budget on
  -- alternatives the required neighbours already ruled out.
  local before, after = neighbours()
  for i, r in pairs(all) do
    local index = group[i]
    if (not owners[index] or owners[index][i])
      and separate(before[index], index) and separate(index, after[index]) then
      reads[i] = r
    end
  end
  if not requestsCover(events, reads, replies, unknown, inherited) then return false end
  local function hiddenConflict(through)
    -- A later read can itself force an inference. Only inspect
    -- the selected prefix until those choices have been made.
    local prefix = events
    if through < #events then
      prefix = {}
      for i = 1, through do prefix[i] = events[i] end
    end
    local _, anchors, conflict = skippedReadsFit(prefix, reads, all, replaced, period.synthetic)
    return conflict, anchors
  end
  -- Do not spend the budget on later choices if the selected
  -- prefix already requires impossible channel ages.
  local function channelConflict(through)
    -- Later mandatory replies can already fix START's halfway
    -- alignment. Seed each prefix with those unavoidable ties,
    -- without sharing mutable bounds between search branches.
    -- No optional read caused a mandatory tie. Other channels
    -- can still acquire a tie and need a second pass.
    local known = {}
    for clock, shared in pairs(forced) do
      if shared.tie then known[clock] = { tie = shared.tie, forced = {} } end
    end
    local fits, last, prior, chain = selectedChannelsFit(events, reads, all, period.synthetic, through,
      nil, nil, known)
    if not fits then return chain or { prior, last } end
  end
  -- Visit each combination once. Choosing the earliest possible
  -- activation maximizes the remaining opportunities. Also allow
  -- a hidden activation to suppress an earlier read when keeping
  -- it would leave no time to suppress the next mandatory read.
  -- Keep the saved bounds in this call only. Restoring them
  -- and returning frees the whole table before the alternative
  -- search descends. A nil result means no choice was needed.
  local function withRequest(i, r, possible, through)
    local nextAt = adjacent(repeatDeadline(r.low, 2), 1)
    local changed = {}
    for j = i + 1, #events do
      local later = reads[j]
      if later then
        -- A hidden close after expiry can separate the reads.
        -- Check continued guards across this gap in skippedReadsFit.
        if r.block ~= later.block or r.gap ~= later.gap or later.low - r.high > 2 then break end
        if not requestIntervalFits(events, reads, i, j, 2, period.synthetic, true)
          or (r.joined and later.joined == r.joined) then
          changed[j], reads[j] = later, nil
        elseif later.low < nextAt then
          changed[j] = later
          reads[j] = setmetatable({ low = nextAt }, { __index = later })
        end
      end
    end
    if next(changed) then
      -- Only later bounds have changed. Check the prefix once
      -- here, before exploring either alternative.
      local conflict = through and hiddenConflict(through) or channelConflict(i)
      if not conflict then
        chosen[i] = true
        if possible(i + 1, true) then return true end
        chosen[i] = nil
      end
      for j, earlier in pairs(changed) do reads[j] = earlier end
      return false, conflict
    end
  end
  local function reconsider(conflict, i, possible)
    local function retry(index)
      local read = reads[index]
      -- Try a fresh cast before dropping a request that depended
      -- on retaining an older one. A discarded SENT cannot return.
      if i > #events and read.latest and read.block < (replaced[read.cast] or math.huge) then
        local old = replaced[read.cast]
        replaced[read.cast] = read.block
        local fits = possible(i)
        replaced[read.cast] = old
        if fits then return true end
      end
      -- Higher choices already have their own skip path.
      if not chosen[index] then
        local saved = reads[index]
        reads[index] = nil
        local fits = possible(i)
        reads[index] = saved
        if fits then return true end
      end
    end
    -- Several inferred reads can depend on one activation.
    -- Try each alternative once, in reverse conflict order.
    local tried = {}
    for n = #conflict, 1, -1 do
      local index = conflict[n]
      if not tried[index] then
        tried[index] = true
        if retry(index) then return true end
      end
    end
    return false
  end
  local function possible(start, checked, initial)
    -- Only the initial history was checked above. A retry
    -- can start at the very first read after dropping it.
    if not initial then
      if not takeStep() then return true end
      if not requestsCover(events, reads, replies, unknown, inherited) then return false end
    end
    -- Rebuild the selected prefix before exploring later choices.
    -- A contradiction already forced by this inference cannot be
    -- resolved by decisions after it.
    local sequence, skipped, through = {}, {}, nil
    for i = 1, #events do
      local r = reads[i]
      if not r and all[i] and all[i].cast then skipped[all[i].cast] = true end
      local conflict = r and castConflict(sequence, reads, i, r)
      -- Descending past a choice leaves earlier decisions intact.
      -- Reconsidering an earlier request invalidates that prefix.
      if conflict then
        -- A retry is also a branch. Resolve any earlier hidden
        -- conflict before spending the budget on later reads.
        local earlier = through and hiddenConflict(through) or channelConflict(i)
        if earlier then return reconsider(earlier, through or i, possible) end
        return reconsider(conflict, i, possible)
      end
      if r and r.inferFrom and skipped[r.cast] and (not checked or i >= start) then through = i end
      if r and i >= start then
        local fits, rejected = withRequest(i, r, possible, through)
        if rejected then return reconsider(rejected, through or i, possible) end
        if fits then return true end
        if fits == false then
          reads[i] = nil
          fits = possible(i + 1, true)
          reads[i] = r
          return fits
        end
      end
    end
    local conflict, anchors = hiddenConflict(#events)
    if anchors or conflict then return reconsider(anchors or conflict, #events + 1, possible) end
    return true
  end
  return possible(1, nil, true)
end

-- Probe still files receipts for a few seconds after a timeout.
-- A silent pause can hide Fishing SENT and make bag and spell
-- events visible after expiry. A later channel part on the opening
-- cast rules out that replacement. A pending item request likewise
-- cannot produce another reply without another loot read.
local function possibleAfterExpiry(w, ring, first, finish, read, period, lost, cutoff, stored)
  local by, replies, receipt, unknown = math.huge, {}, #w.receipts, 0
  for i = finish, first, -1 do
    local row = ring[i]
    if lootRead(row.e) then first = i + 1; break end
    if row.e == "GET_ITEM_INFO_RECEIVED" and positiveInteger(row.itemID) then
      if replies[row.itemID] then return false end
      replies[row.itemID] = true
    elseif row.e == "GET_ITEM_INFO_RECEIVED" then
      unknown = unknown + 1
    end
    local judgment = row.e == "CATCH_CONFIRMED" or row.e == "CATCH_UNCONFIRMED"
    if timeRecorded(row.t) and (not judgment or immediateVerdict(row)) then by = math.min(by, row.t) end
    -- A lost receipt must meet the raw cutoff. Earlier handlers
    -- precede its Log, even when its general timestamp is gone.
    -- Earlier own messages still have their saved receipt times.
    if i == lost then
      by = math.min(by, math.floor(cutoff * 1000 + 0.5) / 1000)
    elseif i <= stored and row.e == "CHAT_MSG_LOOT" and row.mine == true and row.itemID then
      by = math.min(by, w.receipts[receipt].t)
      receipt = receipt - 1
    end
    if channelAfter(w.cast, by) then
      period.spells = period.spells or fishingSpells()
      if row.e == "UNIT_SPELLCAST_SENT" or needsFishing(period, row) then return false end
      local key = CHANNEL_PART[row.e]
      if key and (not w.cast[key] or w.cast[key].t > by) then return false end
    end
  end
  for i = read + 1, #w.ev do
    local e = w.ev[i]
    if e.e == "GET_ITEM_INFO_RECEIVED" and replies[e.itemID] then return false end
  end
  local fits = repliesFit(w, replies, unknown, period)
  if period.unresolved and first <= finish and not period.history.disputed then
    period.history.disputed = { window = w.id, ring = ring, first = first, last = finish }
  end
  return fits
end

-- Read the surviving chats in order. A full buffer explains
-- an observed loss but cannot establish a complete receipt list.
local function timeoutFloor(w, ring, first, finish, floor, evicted, previous, period)
  if w.ended ~= "timeout" then return floor end
  local logged, read, latest = 0, 1, latestTime(w.t0)
  for k, e in ipairs(w.ev) do
    if k > 1 and lootRead(e.e) then
      -- Dispatch still had to meet the previous deadline.
      -- WindowFor can sample at most one tick later.
      latest = math.min(latestTime(e.t), nextTick(latest + Report.WINDOW_TIMEOUT, ONE_MS))
      read = k
    end
    if e.e == "CHAT_MSG_LOOT" and e.mine and e.itemID then logged = logged + 1 end
  end
  local start = math.max(earliestTime(w.t0), previousTick(earliestTime(w.ev[read].t)))
  -- A repeat cannot be taken before the preceding handler.
  if read > 1 then start = math.max(start, earliestTime(w.ev[read - 1].t)) end
  -- As in receiptPeriod, even the final dispatch must have
  -- preceded expiry. It can tighten a rounded repeat read.
  local last = #w.ev
  local active = dispatchAt(w.ev[last], previous or (last > 1 and w.ev[last - 1].t or w.t0))
  if not evicted then
    -- The surviving copy follows dispatch, any intermediate
    -- clock reads, and Log. As in receiptPeriod, bound them together.
    local span = (2 + (READS_BEFORE_LOG[w.ev[last].e] or 0)) * ONE_MS
    active = math.max(active, previousTick(earliestTime(floor), span))
  end
  local expires = math.max(start + Report.WINDOW_TIMEOUT, active)
  local count = #w.receipts
  if count > RECEIPT_CAP then return nil end
  -- The timeout must also keep its last receipt inside the tail.
  -- A later handler can place an untimed chat before either limit.
  if count > logged then
    expires = math.max(expires, previousTick(earliestTime(w.receipts[count].t), Report.RECEIPT_TAIL, true))
  end
  latest = latest + Report.WINDOW_TIMEOUT
  if period then
    expires = math.max(expires, period.first)
    latest = math.min(latest, period.last)
  end
  if logged < count then latest = math.min(latest, adjacent(latestTime(w.receipts[logged + 1].t), -1)) end
  -- An evicted prefix changes which general copy belongs
  -- to the last receipt. Log follows it by up to one tick.
  local chats = {}
  for i = first, finish do
    local row = ring[i]
    if row.e == "CHAT_MSG_LOOT" and row.mine == true and row.itemID then
      chats[#chats + 1] = row
    end
  end
  local possible
  if count == RECEIPT_CAP and period then
    -- Only the second pass knows the preceding window's upper
    -- bound. A handler absent from the window also proves expiry
    -- before its dispatch. An immediate judgment after that
    -- handler bounds it even when the handler has no time.
    local dispatched = false
    for i = first, finish do
      local row = ring[i]
      local judgment = row.e == "CATCH_CONFIRMED" or row.e == "CATCH_UNCONFIRMED"
      if not judgment then dispatched = true end
      if dispatched and timeRecorded(row.t) and (not judgment or immediateVerdict(row)) then
        latest = math.min(latest, adjacent(latestTime(row.t), -1))
        break
      end
    end
    period.expires = latest
    possible = latest + Report.RECEIPT_TAIL
  end
  local function fits(at, lower)
    local overflow, stored = false, first - 1
    local deadline, copy = expires, chats[count - at]
    if copy and timeRecorded(copy.t) then
      local receipt = previousTick(earliestTime(copy.t))
      deadline = math.max(deadline, previousTick(receipt, Report.RECEIPT_TAIL, true))
    end
    if deadline > latest then return false end
    local cutoff = deadline + Report.RECEIPT_TAIL
    local required, during = first - 1, first - 1
    for k = first, finish do
      local row = ring[k]
      local verdict = row.e == "CATCH_CONFIRMED" or row.e == "CATCH_UNCONFIRMED"
      if timeRecorded(row.t) and (not verdict or immediateVerdict(row)) then
        if latestTime(row.t) <= cutoff then required = k end
        if latestTime(row.t) <= deadline then during = k end
      end
    end
    for i = first, finish do
      local row = ring[i]
      local timed = timeRecorded(row.t)
      -- An ordinary handler forced before expiry needs a window
      -- row. Only judgments are written separately from Probe:Log.
      if i <= during and row.e ~= "CATCH_CONFIRMED" and row.e ~= "CATCH_UNCONFIRMED" then return false end
      if row.e == "CHAT_MSG_LOOT" and row.mine == true and row.itemID then
        if at < count then
          local r = w.receipts[at + 1]
          if r.itemID ~= row.itemID or r.count ~= row.count or r.t < lower
            or (timed and not copyTimeFits(r, row)) then return false end
          lower, at, stored = r.t, at + 1, i
        elseif i <= required or (possible and (not timed or previousTick(earliestTime(row.t)) <= possible)
          and earliestTime(lower) <= possible) then
          if not possible then return false end
          overflow = overflow or i
        end
      end
      -- A deferred judgment bounds only later handlers. Even
      -- an untimed chat carries its receipt's lower bound.
      if timed then
        local judgment = row.e == "CATCH_CONFIRMED" or row.e == "CATCH_UNCONFIRMED"
        if row.t < lower and (not judgment or immediateVerdict(row)) then return false end
        lower = math.max(lower, row.t)
      end
    end
    return at == count, overflow, stored, overflow and overflow > required
  end
  -- Missing receipts must form a prefix older than the first
  -- surviving row. Only possible if every active copy rolled out.
  -- At capacity even an exact match can also be a second
  -- message after the matching copy rolled out. Check every
  -- feasible prefix for loss before accepting the first fit.
  local match
  for at = logged, evicted and count or logged do
    if period and period.unresolved then return nil end
    local lower = at == logged and floor or w.receipts[at].t
    local ok, overflow, stored, optional = fits(at, lower)
    if ok and not possible then return lower end
    -- Competing explanations must obey the same handler rules.
    -- A second reply to a consumed request is impossible even
    -- when it would place the disputed message outside the tail.
    if ok and possibleAfterExpiry(w, ring, first, finish, read, period, overflow, possible, stored) then
      if overflow then return nil, true end
      match = match or lower
    elseif ok and optional and not match then
      -- The earliest possible timeout need not include this chat.
      -- If it came later, its preceding handlers need not meet
      -- the deadline for a lost receipt.
      if possibleAfterExpiry(w, ring, first, finish, read, period, nil, nil, stored) then match = lower end
    end
  end
  if period and period.unresolved then return nil end
  return match
end

-- A deferred judgment may describe an earlier handler. All
-- judgments must predate the handler that follows them.
local function nextAlignedHandler(w, j, ring, index, finish, floor)
  local nextHandler = skipVerdicts(ring, index, finish)
  for i = index, nextHandler - 1 do
    local row = ring[i]
    if timeRecorded(row.t) then
      if row.t > w.ev[j].t or (immediateVerdict(row) and row.t < floor) then return nil end
      floor = math.max(floor, row.t)
    end
  end
  return nextHandler
end

-- After an untimed event its recorded window time still bounds
-- the first ordinary handler in that login. The backward scan
-- already checks subsequent general times against one another.
local function tailClocksFit(ring, index, finish, floor)
  for i = index, finish do
    local row = ring[i]
    if timeRecorded(row.t) then
      local verdict = row.e == "CATCH_CONFIRMED" or row.e == "CATCH_UNCONFIRMED"
      if not verdict or immediateVerdict(row) then return row.t >= floor end
    end
  end
  return true
end

local function sameKind(a, b)
  return a.e == b.e or (lootRead(a.e) and lootRead(b.e))
end

-- A different player's chat cannot account for an own receipt.
-- The same item and stack must be present on both copies.
local function conflictingChat(w, e, row)
  if w.ended ~= "timeout" or e.e ~= "CHAT_MSG_LOOT" then return false end
  if not e.mine and not row.mine then return false end
  return e.mine ~= row.mine or e.itemID ~= row.itemID or e.count ~= row.count
end

-- The beginning of the ring can cut through the last interval
-- of this window. If no suffix survived, even the final event
-- was evicted before the first remaining handler ran.
local function evictedFloor(w, ring, finish, limit, period)
  finish = throughUntimed(ring, finish, limit)
  local last = #w.ev
  -- Even the last active chat could be a later message on
  -- the same tick. At capacity, keep the longest alignment but
  -- also check shorter suffixes and complete eviction for loss.
  local checkLoss = period and #w.receipts == RECEIPT_CAP
  local aligned, matched, confirmed, uncertain
  local first = last
  while first > 0 and not lootRead(w.ev[first].e) do first = first - 1 end
  for start = math.max(first + 1, last - finish + 1), last do
    local index, fits, floor = 1, true, w.ev[start - 1].t
    local conflict, repeatAfter, intact = false, false, true
    local previous
    for j = start, last do
      local nextIndex = nextAlignedHandler(w, j, ring, index, finish, floor)
      if not nextIndex then
        conflict = true
        nextIndex = skipVerdicts(ring, index, finish)
        for i = index, nextIndex - 1 do
          if timeRecorded(ring[i].t) and ring[i].t > w.ev[last].t then repeatAfter = true end
        end
      end
      if j == last then
        -- The last dispatch follows the preceding general copy
        -- and any intervening judgments, even if filed late.
        previous = floor
        for k = index, nextIndex - 1 do
          if timeRecorded(ring[k].t) then previous = math.max(previous, ring[k].t) end
        end
      end
      index = nextIndex
      if index > finish or not sameKind(w.ev[j], ring[index]) or conflictingChat(w, w.ev[j], ring[index])
        or (timeRecorded(ring[index].t) and (not copyTimeFits(w.ev[j], ring[index])
          or (j < last and ring[index].t > w.ev[j + 1].t))) then
        fits = false
        break
      end
      if not samePayload(w.ev[j], ring[index], 0) then intact = false end
      floor = timeRecorded(ring[index].t) and ring[index].t or w.ev[j].t
      index = index + 1
    end
    -- An unfiled judgment can precede the first surviving Log.
    -- Even then, it follows the last evicted handler if immediate.
    if fits and tailClocksFit(ring, index, finish, floor) then
      local valid, overflow = timeoutFloor(w, ring, index, finish, floor, false, previous, period)
      if period and period.unresolved then return nil end
      if not conflict then
        -- An intact sequence can rule out loss inferred only
        -- from changed payloads, whichever match is longer.
        if overflow then
          if intact then return nil end
          uncertain = true
        elseif valid and intact then
          confirmed = true
        end
        if valid and not aligned then
          aligned, matched = w.ev[start - 1].t, index - 1
          if not checkLoss then return aligned, matched end
        end
      elseif valid and not aligned and intact and not repeatAfter then
        -- An earlier judgment within the window cannot establish
        -- a second sequence without independent evidence.
        return nil
      end
    end
  end
  local floor, overflow = timeoutFloor(w, ring, 1, finish, w.ev[last].t, true, nil, period)
  if period and period.unresolved then return nil end
  -- Complete eviction can also explain a distinct later payload.
  if overflow or (uncertain and not confirmed and not floor) then return nil end
  return aligned or floor, matched
end

-- A changed payload makes the opening sample unavailable to
-- the later check, even if a subsequent read matched perfectly.
local function lostOpening(w, j, ring, index, finish)
  if not lootRead(w.ev[j].e) then return false end
  local last = j
  while last < #w.ev and not lootRead(w.ev[last + 1].e) do last = last + 1 end
  if last == #w.ev then return false end
  local after = index + 1
  while after <= finish and not lootRead(ring[after].e) do after = after + 1 end
  local fits, mismatch = loggedInterval(w, j, last, ring, index + 1, after - 1)
  return not fits or mismatch
end

-- With a retained read the two event sequences have a fixed
-- alignment. The general copy cannot predate its window entry.
local function retainedRange(w, ring, j, last, opening, finish, later, detached, endAt)
  local early, timed = false, later
  local floor = j > 1 and w.ev[j - 1].t or 0
  local index = opening
  for k = j, last do
    -- Without a matching handler, these judgments may already
    -- belong to a later login. Only the known tail bounds them.
    local handler = skipVerdicts(ring, index, finish)
    if handler > finish or not sameKind(w.ev[k], ring[handler]) then break end
    index = nextAlignedHandler(w, k, ring, index, finish, floor)
    if not index then return false end
    if timeRecorded(ring[index].t) then
      -- An earlier marker alone cannot replace the window clock.
      -- A timed follow-up locates it in a contradictory sequence.
      if early then return false end
      if k == 1 and ring[index].t < w.ev[k].t then
        if later then return false end
        early = true
      end
      timed = true
      -- Check both calls together. Rounding the intervening Log
      -- cannot grant a second millisecond of rounding tolerance.
      if k == 1 and not withinTicks(latestTime(w.t0), earliestTime(ring[index].t), 2 * ONE_MS) then return false end
      if (k > 1 or ring[index].t >= w.ev[k].t) and not copyTimeFits(w.ev[k], ring[index]) then return false end
      -- The sample check can resolve competing copies, unless
      -- an unrelated mismatched read already stopped attribution.
      if k < #w.ev and ring[index].t > w.ev[k + 1].t
        and (detached or not paired(w.ev[k], ring[index]) or lostOpening(w, k, ring, index, finish)) then return false end
    end
    floor = timeRecorded(ring[index].t) and math.max(w.ev[k].t, ring[index].t) or w.ev[k].t
    index = index + 1
  end
  return tailClocksFit(ring, index, endAt, floor), timed
end

-- Unmatched handlers between two assigned reads share a login.
-- A delayed judgment constrains later events, not earlier ones.
local function gapClocksFit(w, prior, nextRead, ring, first, last)
  local floor, bound = w.ev[prior].t, w.ev[nextRead].t
  for i = last, first, -1 do
    local row = ring[i]
    if timeRecorded(row.t) then
      if row.t > bound then return false end
      local judgment = row.e == "CATCH_CONFIRMED" or row.e == "CATCH_UNCONFIRMED"
      if not judgment or immediateVerdict(row) then bound = row.t end
    end
  end
  return bound >= floor
end

local function retainedClocksFit(w, ring, opening, finish, detached, endAt)
  local j, last, later = #w.ev, #w.ev, false
  while j > 1 and not lootRead(w.ev[j].e) do j = j - 1 end
  -- A window may include several reads. Walk back through the
  -- aligned prefix without crossing its first event or a gap.
  while opening > 1 and j > 1 do
    local row = ring[opening - 1]
    if row.e == "CATCH_CONFIRMED" or row.e == "CATCH_UNCONFIRMED" then
      opening = opening - 1
    elseif sameKind(row, w.ev[j - 1]) then
      -- A changed read stops sample attribution for older intervals.
      -- Detect it before checking the earliest surviving copy.
      if row.e ~= w.ev[j - 1].e then detached = true end
      j, opening = j - 1, opening - 1
    else
      -- A gap breaks this interval, but the preceding pair of
      -- reads still anchors the earlier events. Never align
      -- events through a gap or use a later login to split it.
      detached = true
      local prior, copy = j - 1, opening - 1
      while prior > 0 and not lootRead(w.ev[prior].e) do prior = prior - 1 end
      while copy > 0 and not lootRead(ring[copy].e) do copy = copy - 1 end
      if prior == 0 then break end
      local before = skipVerdicts(ring, opening, finish) - 1
      if not gapClocksFit(w, prior, j, ring, copy + 1, before) then return false end
      -- A judgment in a gap may precede a missing handler. Keep
      -- it with the last known sample, even if the read is gone.
      opening = before + 1
      if copy == 0 then break end
      -- A gap separates the matches, but a timed copy still
      -- locates the opening across every intervening gap.
      local ok
      ok, later = retainedRange(w, ring, j, last, opening, finish, later, detached, endAt)
      if not ok then return false end
      last, finish, endAt = j - 1, opening - 1, opening - 1
      j, opening = prior, copy
    end
  end
  return retainedRange(w, ring, j, last, opening, finish, later, detached, endAt)
end

-- Before the earliest saved read there can be at most one
-- backward jump per previous login. A delayed judgment bounds
-- later handlers only, just as it does between windows.
local function prefixClocksFit(w, ring, finish)
  local available, bound = (tonumber(session(w)) or 1) - 1, w.t0
  -- A later ordinal implies an earlier opening in this login.
  -- Once that read is gone, so are all events from older logins.
  if not s(w.id):match("%.1$") then available = 0 end
  for i = finish, 1, -1 do
    local row = ring[i]
    if timeRecorded(row.t) then
      if row.t > bound then
        if available <= 0 then return false end
        available, bound = available - 1, math.huge
      end
      local judgment = row.e == "CATCH_CONFIRMED" or row.e == "CATCH_UNCONFIRMED"
      if not judgment or immediateVerdict(row) then bound = row.t end
    end
  end
  return true
end

-- A login need not open a window. Count backward jumps.
local function sessionEnd(w, successor, sessions, ring, finish, readAt, detached)
  local nextSession = successor and session(successor) or tostring(sessions)
  if session(w) == nextSession then return finish end
  local jumps = (tonumber(nextSession) or 0) - tonumber(session(w))
  local bound = successor and successor.t0 or math.huge
  local endAt, retainedRead = 0, false
  for i = finish, 1, -1 do
    local row = ring[i]
    local timed = timeRecorded(row.t)
    local reset = timed and row.t > bound
    if reset then
      jumps = jumps - 1
      if endAt > 0 then return nil end -- more resets than intervening logins
      if jumps == 0 then endAt = i end
      bound = math.huge
    end
    -- The opening itself can establish the last jump. Older
    -- events may predate the window's login.
    if lootRead(row.e) then retainedRead = i; break end
    -- Unfiled verdicts can be written on another frame. They
    -- predate the next event but need not follow the previous one.
    local judgment = row.e == "CATCH_CONFIRMED" or row.e == "CATCH_UNCONFIRMED"
    if timed and (not judgment or immediateVerdict(row)) then bound = row.t end
  end
  -- The window timestamps the read before its general copy.
  -- Even if that copy is gone or damaged, the following handlers
  -- cannot predate the read without one more reset.
  if endAt > 0 and readAt > bound then return nil end
  -- Only a recorded later login creates a boundary to test.
  -- Extra logins cannot split an already aligned window.
  if retainedRead and tonumber(nextSession) then
    if not retainedClocksFit(w, ring, retainedRead, finish, detached, endAt) then return nil end
  end
  local timeout
  if endAt > 0 and not retainedRead then
    if w.ended == "timeout" then
      timeout = { window = w, ring = ring, finish = endAt, limit = finish, bound = bound }
    end
    local floor, matched = evictedFloor(w, ring, endAt, finish)
    if not floor or floor > bound then return nil end
    -- Keep untimed suffix rows with the closes they identified.
    if matched and matched > endAt then endAt = matched end
  end
  return endAt, timeout
end

-- Fishing events are never filtered. A missing SENT can still
-- leave a first channel sample in the ring.
local function placeCast(w, ring, at, spells, sameLogin, order, sample)
  local cast, first, sent = w.cast, 1, nil
  for i = at - 1, 1, -1 do
    local msg = ring[i]
    if lootRead(msg.e) then first = i; break end
    if msg.e == "UNIT_SPELLCAST_SENT" then
      first = i
      if msg.spellID == cast.spell and (sameLogin or spells[cast.spell])
        and (spells[cast.spell] or not timeRecorded(msg.t) or msg.t >= cast.t) then sent = i end
      break
    end
  end
  -- A Fishing SENT is never filtered. When it supplies the
  -- opening cast, all following events share that login.
  if sent and not sameLogin then
    placeSamples(w, 1, 0, ring, sent, at - 1, at - 1, order)
  end
  local function place(i, part)
    -- A deferred judgment between handlers cannot move a
    -- snapshot before the preceding handler's ring sample.
    local previous
    for j = i - 1, sameLogin and 1 or sent or i, -1 do
      local msg = ring[j]
      if msg.e ~= "CATCH_CONFIRMED" and msg.e ~= "CATCH_UNCONFIRMED" and timeRecorded(msg.t) then
        previous = msg.t
        break
      end
    end
    order.cast[i] = { login = session(w), opening = w.ev[1], part = part, logged = ring[i].t, previous = previous,
      start = part == cast.start }
  end
  if sent then
    place(sent, cast)
    local seen = {}
    for i = sent + 1, at - 1 do
      local msg = ring[i]
      local key = CHANNEL_PART[msg.e]
      if key and not seen[key] then
        seen[key] = true
        local part = cast[key]
        if part and part.spell == msg.spellID and part.name == msg.name then
          place(i, part)
        elseif part and spells[part.spell] then
          -- A Fishing part would always have been logged.
          sample.outOfOrder = true
        end
      end
    end
    return
  end
  if not sameLogin then return end
  local fishing = spells[cast.spell] and earliestTime(cast.t)
  if not fishing then
    -- Crafting replaces the cast but leaves Fishing context in
    -- effect. The ring timestamp can trail SENT by two ticks.
    for i = first, 1, -1 do
      local msg = ring[i]
      if msg.e == "UNIT_SPELLCAST_SENT" and spells[msg.spellID] and timeRecorded(msg.t) then
        fishing = previousTick(earliestTime(msg.t), 2 * ONE_MS)
        -- Every earlier sample in this login bounds SENT itself,
        -- even when a delayed judgment follows a newer sample.
        for j = i - 1, 1, -1 do
          local prior = ring[j]
          if timeRecorded(prior.t) then fishing = math.max(fishing, earliestTime(prior.t)) end
          if lootRead(prior.e) then break end
        end
        break
      end
      if lootRead(msg.e) then break end
    end
  end
  local earliest = {}
  -- Between this last cast and the opening there is no way
  -- to renew Fishing context. A filtered event recorded strictly
  -- after SENT proves SENT itself could not have been filtered.
  local loggedCast = spells[cast.spell]
  do
    local ctx, lower = { spells = spells }, -math.huge
    for i = first, at - 1 do
      local msg = ring[i]
      local timed = timeRecorded(msg.t)
      -- Even a judgment filed late bounds the next handler.
      earliest[i] = timed and msg.t or lower
      if needsFishing(ctx, msg) then
        if earliest[i] > cast.t then loggedCast = true end
      end
      if timed then lower = math.max(lower, msg.t) end
    end
  end
  -- An older retained handler rules out eviction of SENT.
  -- Capture may have been off for that cast, so a channel
  -- event tied with it can belong to the preceding cast.
  if not sent and loggedCast then
    for i = first, at - 1 do
      local msg = ring[i]
      local judgment = msg.e == "CATCH_CONFIRMED" or msg.e == "CATCH_UNCONFIRMED"
      if not judgment or immediateVerdict(msg) then
        -- A different SENT is independently earlier, even on a tie.
        if msg.e == "UNIT_SPELLCAST_SENT" and msg.spellID ~= cast.spell then loggedCast = false end
        if timeRecorded(msg.t) and msg.t < cast.t then loggedCast = false end
        if timeRecorded(msg.t) then break end
      end
    end
  end
  local function compatible(part, msg, i)
    -- A missing time cannot make this handler later than
    -- the next timed handler. Deferred judgments are the
    -- exception because they can be filed out of order.
    if part and not timeRecorded(msg.t) then
      for j = i + 1, at - 1 do
        local nextRow = ring[j]
        local judgment = nextRow.e == "CATCH_CONFIRMED" or nextRow.e == "CATCH_UNCONFIRMED"
        if timeRecorded(nextRow.t) and (not judgment or immediateVerdict(nextRow)) then
          if nextRow.t < part.t then return false end
          break
        end
      end
    end
    return part and part.t <= w.t0 and msg.spellID == part.spell and msg.name == part.name
      and (not timeRecorded(msg.t) or (part.t <= msg.t and msg.t <= w.t0
        and withinTicks(latestTime(part.t), earliestTime(msg.t), 2 * ONE_MS)))
  end
  for _, key in ipairs({ "start", "stop" }) do
    local part, visible = cast[key], nil
    if part and part.t <= w.t0 then
      local by = math.min(latestTime(w.t0), nextTick(latestTime(part.t), ONE_MS))
      visible = spells[part.spell] or (fishing and by - fishing <= 40)
    end
    -- A surviving earlier SENT (even at the same timestamp)
    -- precedes all channel parts of the replacement cast.
    local retained = ring[first].e == "UNIT_SPELLCAST_SENT"
    local later = false
    for i = first, at - 1 do
      local msg = ring[i]
      local timed = timeRecorded(msg.t)
      local judgment = msg.e == "CATCH_CONFIRMED" or msg.e == "CATCH_UNCONFIRMED"
      if part and (not judgment or immediateVerdict(msg))
        and timed and msg.t < part.t then retained = true end
      if CHANNEL_PART[msg.e] == key then
        -- A tied STOP or START can precede an unrecorded cast.
        -- Use it as proof of a repeat only if that first part
        -- was itself already sampled on the same tick.
        local tied = loggedCast and part and part.t == cast.t and earliest[i] == cast.t
        local follows = tied or earliest[i] > cast.t
        local matches = compatible(part, msg, i)
        local required = visible or not spells[msg.spellID] or (timed and part and part.t > msg.t)
        if follows and (not part or part.t > w.t0 or (retained and required and not matches)) then
          sample.outOfOrder = true
        end
        if matches or follows then
          -- A possible eviction alone cannot establish that a
          -- compatible first event in this login was a repeat.
          if matches and (retained or not later) then place(i, part) end
          retained = false
          break
        end
      end
      -- A separate earlier handler logged strictly after the part
      -- proves that the surviving channel event is a repeat.
      if not judgment and timed and part and msg.t > part.t then later = true end
    end
    -- If its Log was required and absent, only acquisition
    -- in the new window can account for this part.
    if visible and retained then sample[part] = w.ev[1] end
  end
end

-- Every stored loot read also enters the general ring. Align the
-- surviving suffix backwards by reads, never by timestamp alone.
-- Closes between reads in a window appear in both logs. A "next"
-- window is also still logging at the following opening.
local function ringSamples(ws, events, sessions, spells)
  local ring = eventSuffix(events)
  local sample, at, order = {}, #ring, { shifted = {}, cast = {}, clocks = {} }
  local run = {}
  -- An extra block can contain multiple reads (READY and OPENED,
  -- for example). Try each earlier alignment of the surviving run.
  -- Only timestamps that differ between compatible prefixes are
  -- uncertain. The recorder keeps at most 600 general events.
  -- A competing copy may disprove an aligned timestamp only if
  -- its own timestamps can coexist. Log samples the window before
  -- the general ring. A judgment written later may predate the
  -- preceding event, but still bounds the next one.
  local function orderedCopy(pair, following, index, finish)
    local rows, j, floor = pair.w.ev, pair.j, 0
    local successor = following and following.w
    local through = finish
    if pair.last == #rows then through = sessionEnd(pair.w, successor, sessions, ring, finish, rows[pair.j].t) or 0 end
    for i = index, finish do
      local msg = ring[i]
      if msg.e == "CATCH_CONFIRMED" or msg.e == "CATCH_UNCONFIRMED" then
        if (j <= pair.last or i <= through) and timeRecorded(msg.t) then
          if immediateVerdict(msg) and msg.t < floor then return false end
          floor = math.max(floor, msg.t)
        end
      elseif j <= pair.last then
        if rows[j].t < floor then return false end
        if timeRecorded(msg.t) and not paired(rows[j], msg) then return false end
        floor = timeRecorded(msg.t) and msg.t or rows[j].t
        j = j + 1
      else
        break
      end
    end
    -- Even a partial copy must precede the following event.
    if rows[j] then return floor <= rows[j].t end
    return not successor or session(pair.w) ~= session(successor) or floor <= successor.t0
  end
  local function discardShifted()
    -- At Probe.MAX_WINDOWS, extra older rows can be genuine.
    -- Even exact repeats can share a millisecond. Do not weaken
    -- a fully aligned timestamp check on that evidence alone.
    if #run == 0 or #ws >= 400 then return end
    for start = at, 1, -1 do
      if lootRead(ring[start].e) then
        local index, uncertain = start, {}
        for i = #run, 1, -1 do
          local pair, candidate = run[i], ring[index]
          if not paired(pair.read, candidate) then break end
          local nextRead = index + 1
          while nextRead <= #ring and not lootRead(ring[nextRead].e) do nextRead = nextRead + 1 end
          local fits, _, closes = loggedInterval(pair.w, pair.j, pair.last, ring, index + 1, nextRead - 1, true, run[i - 1])
          if not fits or not orderedCopy(pair, run[i - 1], index, nextRead - 1) then break end
          if closes then
            for e, t in pairs(closes) do
              if sample[e] ~= t then uncertain[#uncertain + 1] = e end
            end
          end
          if candidate.t ~= pair.row.t then uncertain[#uncertain + 1] = pair.read end
          index = nextRead
        end
        -- A shorter match that ends before the retained run cannot
        -- account for the intervening reads in the evicted prefix.
        if index > at then
          for _, e in ipairs(uncertain) do
            sample[e] = nil
            order.shifted[e] = true
          end
        end
      end
    end
  end
  local function aligned(w, j, last, finish, successor, prior)
    local e, row = w.ev[j], ring[at]
    -- A changed payload disqualifies this timestamp but leaves the
    -- positions of earlier independent intervals intact.
    local fits, mismatch, closes = loggedInterval(w, j, last, ring, at + 1, finish)
    local through = finish
    if last == #w.ev then
      through = sessionEnd(w, successor, sessions, ring, finish, w.ev[j].t, row.e ~= e.e or not fits or mismatch)
    end
    if not through then sample.outOfOrder = true; return false end
    if row.e ~= e.e or not fits then
      discardShifted()
      return false
    end
    if closes then
      for event, t in pairs(closes) do sample[event] = t end
    end
    if mismatch or not paired(e, row) then
      discardShifted()
    else
      sample[e] = row.t
      if j == 1 and w.cast then
        local sameLogin = session(w) == "1" or (prior and session(prior) == session(w))
        -- Check the retained interval even when a filtered or
        -- replaced cast leaves no corresponding snapshot.
        if sameLogin then
          for i = at - 1, 1, -1 do
            local msg = ring[i]
            if lootRead(msg.e) then break end
            if msg.e ~= "CATCH_CONFIRMED" and msg.e ~= "CATCH_UNCONFIRMED" and timeRecorded(msg.t) then
              order.clocks[i] = { login = session(w), opening = e, t = msg.t }
            end
          end
        end
        placeCast(w, ring, at, spells, sameLogin, order, sample)
      end
    end
    placeSamples(w, j, last, ring, at, finish, through, order)
    -- Keep the position even without a usable timestamp. A
    -- duplicated prefix can still match across this read.
    run[#run + 1] = { read = e, row = row, w = w, j = j, last = last, index = at }
    return true
  end
  -- A mismatched opening stops sample attribution. Its position
  -- still separates the preceding intervals in the general log.
  local detached = false
  for i = #ws, 1, -1 do
    local w = ws[i]
    local last, endAt = #w.ev, at
    for j = #w.ev, 1, -1 do
      if lootRead(w.ev[j].e) then
        while at > 0 and not lootRead(ring[at].e) do at = at - 1 end
        if at == 0 then
          if last == #w.ev and w.ended ~= "next" then
            endAt, sample.timeout = sessionEnd(w, ws[i + 1], sessions, ring, endAt, w.ev[j].t)
            if not endAt then return { outOfOrder = true } end
            -- Even if the close has left the ring, no paired event
            -- in this interval can follow the next opening in the
            -- same session. A shorter match cannot undo this.
            local nextWindow = ws[i + 1]
            if nextWindow and session(nextWindow) == session(w) then
              for k = 1, endAt do
                local msg = ring[k]
                if timeRecorded(msg.t) and msg.t > nextWindow.t0 then
                  for pos = j + 1, last do
                    if paired(w.ev[pos], msg) then return { outOfOrder = true } end
                  end
                end
              end
            end
          end
          if detached then return checkJudgments(sample, order, #ring) end
          local ctx = { successor = ws[i + 1], samples = sample, spells = spells }
          ctx.order = order
          -- A judgment can remain after the entire window has
          -- fallen out of the ring. It still bounds the next read.
          placeSamples(w, 1, 0, ring, 1, endAt, endAt, order)
          remainingCloses(w, j, last, ring, endAt, sample, ctx)
          return checkJudgments(sample, order, #ring)
        end
        if detached then
          if last == #w.ev and not sessionEnd(w, ws[i + 1], sessions, ring, endAt, w.ev[j].t, true) then
            return { outOfOrder = true }
          end
        elseif not aligned(w, j, last, endAt, ws[i + 1], ws[i - 1]) then
          detached = true
        end
        last, endAt = j - 1, at - 1
        at = at - 1
      end
    end
  end
  if detached then return checkJudgments(sample, order, #ring) end
  -- Before the first saved window a judgment can belong to
  -- an earlier login, unless this is the first login itself.
  if ws[1] and session(ws[1]) == "1" then
    placeSamples(ws[1], 1, 0, ring, 1, at, at, order)
  end
  local prefix = at
  while at > 0 and not lootRead(ring[at].e) do at = at - 1 end
  if at > 0 then
    discardShifted()
  elseif ws[1] and not prefixClocksFit(ws[1], ring, prefix) then
    sample.outOfOrder = true
  end
  return checkJudgments(sample, order, #ring)
end

-- The elapsed channel age bounds the interval to the following
-- read, whether it rejoins or starts another window. A channel that
-- started after the deadline's anchor has at most that whole interval.
local function readFitsDeadline(history, lastStart, closed, closeRead, age, activeBy, prior)
  if not age then return true end
  local first, duration
  if closed then
    duration = Report.WINDOW_TAIL
    if lastStart and lastStart.afterClose then first = 0
    elseif closeRead then first = closeRead.channelAge end
  else
    duration = Report.WINDOW_TIMEOUT
    first = history.expiryAge or (lastStart and 0)
  end
  return readInTime(first, age, duration, activeBy, history.synthetic, prior)
end

-- Only the oldest surviving interval can have an evicted
-- opening. Once the preceding windows and channel samples have
-- constrained its expiry, check that one alignment still fits.
local function timeoutFits(w, gap, first, last, history)
  if not gap or gap.window ~= w then return true end
  local period = { first = first, last = last, windows = history.windows, synthetic = history.synthetic }
  period.deadlines, period.history = history.deadlines, history
  local floor = evictedFloor(w, gap.ring, gap.finish, gap.limit, period)
  return floor and floor <= gap.bound
end

-- WindowFor only ends a window as "next" when it opens another one.
-- Expire runs first. The recorded times have millisecond precision.
local function receiptPeriod(w, successor, history)
  -- WindowFor samples the opening before either copy of Log.
  if history.sample.outOfOrder or w.t0 < (history.sample.before[w.ev[1]] or 0) then return end
  local gained = history.gained
  if w.cast then
    for _, key in ipairs({ "start", "stop" }) do
      local part = w.cast[key]
      if part and history.sample[part] == w.ev[1] and history.sample[w.ev[1]] then
        if part.t < w.t0 or not gainedAtOpening(w, key, part, history.sample) then return end
        gained[part] = true
      end
    end
  end
  history.openBy, history.nextBy = history.nextBy or latestTime(w.t0), nil
  if not openingChannel(w, history) then return end
  history.lastRead, history.joined, history.joinedAt = w.ev[1], nil, nil
  history.readAt = earliestOpening(w, history)
  history.expiryAge = w.ev[1].channelAge
  local timeoutRead = w.ev[1]
  local anchor, lastReadBy = history.readAt, latestOpening(w, history)
  history.requestBounds[w.ev[1]] = { low = anchor, high = lastReadBy, clock = history.clock,
    minimum = history.clock.minimum, openFloor = history.openFloor }
  local previous, deadline, lastClose = w.t0, w.t0 + Report.WINDOW_TIMEOUT
  local closeBy, active
  local closingRead, closingStart, closeRead, closeClock, finalRead
  -- Before the first close the active timeout is measured from a
  -- read. Each close can add only its own three clock calls and tail,
  -- even if the new timestamp rounds up. Keep that elapsed bound
  -- alongside the absolute bound until the channel changes.
  local baseAge, span = history.expiryAge, Report.WINDOW_TIMEOUT
  local startLimit, extensions = span, 0
  local function ageFits(age, by, prior)
    if not age or not baseAge then return true end
    return readInTime(baseAge, age, span, by, history.synthetic, prior)
  end
  local seen, closed, sent = {}, false, false
  local snapshot, replacement = w.cast, replacementEvent(w, successor, history.sample)
  local openingParts, firstSent, lastStart = {}
  local castAt, lastSent, channels = w.cast and w.cast.t, nil, openingParts
  -- Every following dispatch, including the one which splits this
  -- window, must follow the last read without the extra tick allowed
  -- between dispatch and WindowFor. Retain both channel bounds.
  local closeEvent, lastRequest, priorBound
  local function canDispatch(at, by)
    if at > by then return false end
    -- A read can finish one tick after dispatch. If another
    -- handler still ran before expiry, it followed that read.
    if lastRequest then lastRequest.high = math.min(lastRequest.high, by) end
    if closeEvent then
      -- This dispatch still reached the window. Its close must
      -- have occurred within the preceding five seconds.
      local lower = previousTick(at, Report.WINDOW_TAIL, true)
      history.closeAt[closeEvent] = math.max(history.closeAt[closeEvent] or 0, lower)
    end
    if lastClose and baseAge then
      -- A later age can narrow this channel even after several closes.
      -- Keep the earliest START that still allows this dispatch.
      local clock = lastStart and lastStart.clock or history.clock
      local oldest = ageEndpoint(baseAge, 1, history.synthetic)
      -- Walk backwards through the actual additions. Each close
      -- has three clock reads, then Expire adds its tail directly.
      local anchorAt = at
      for _ = 1, extensions do
        anchorAt = previousTick(previousTick(anchorAt, Report.WINDOW_TAIL, true), 3 * ONE_MS)
        if anchorAt == 0 then break end
      end
      anchorAt = previousTick(anchorAt, startLimit, true)
      local first = channelBound(math.max(anchorAt, previousTick(at, span)), oldest, false)
      if not constrain(clock, first, math.huge) then return false end
    end
    -- A START handler sampled its clock before this dispatch, even
    -- when the channel has not appeared on a loot read yet.
    if lastStart and not constrain(lastStart.clock, 0, by) then return false end
    local prior = history.lastRead and history.lastRead.channelAge
    if prior and lastClose then
      if not ageFits(prior, by, true) then return false end
      if not readFitsDeadline(history, lastStart, lastClose, closeRead, prior, by, true) then return false end
      local clock = lastStart and lastStart.clock or history.clock
      local youngest = ageEndpoint(prior, -1, history.synthetic)
      if not constrain(clock, 0, channelBound(by, youngest, true)) then return false end
    end
    -- A START after the close is at least as late as the close,
    -- even if the first rejoin had no channel to measure.
    if lastStart and lastStart.afterClose then
      if not constrain(lastStart.clock, previousTick(at, Report.WINDOW_TAIL, true), math.huge) then return false end
    end
    local age = lastClose and closeRead and closeRead.channelAge
    if not lastClose then
      -- Until the first read after START, expiry still depends on
      -- the previous read. START can be no earlier than that read.
      if lastStart and not history.lastRead then
        return constrain(lastStart.clock, previousTick(at, Report.WINDOW_TIMEOUT, true), math.huge)
      end
      age = history.expiryAge
    end
    if not age then return true end
    local duration = lastClose and Report.WINDOW_TAIL or Report.WINDOW_TIMEOUT
    local clock = lastClose and closeClock or (lastStart and lastStart.clock or history.clock)
    local earliest = channelBound(previousTick(at, duration, true), ageEndpoint(age, 1, history.synthetic), false)
    if not constrain(clock, earliest, math.huge) then return false end
    if lastClose and lastStart and lastStart.afterClose and closeClock ~= lastStart.clock then
      -- Tightening the clock of the first rejoin can also move the
      -- last repeat on that channel. The next START follows both.
      local first = earliestReading(0, latestTime(finalRead.t), finalRead.channelAge, closeClock, history.synthetic)
      return constrain(lastStart.clock, first, math.huge)
    end
    return true
  end
  for i, e in ipairs(w.ev) do
    -- Dispatch checks expiry before the handler reads GetTime for Log.
    -- A previous Log beyond expiry leaves no time to dispatch another event.
    -- OnLoot reads the clock between dispatch and Log. A repeat may
    -- therefore be logged two ticks after the last possible dispatch.
    local slack = (READS_BEFORE_LOG[e.e] or 0) * ONE_MS
    -- Dispatch and any cast samples precede both copies of
    -- the event. All must follow the preceding judgment.
    previous = math.max(previous, history.sample.before[e] or 0)
    if e.t < previous then return end
    -- A close or repeat resets the deadline. Check the dispatch
    -- against the old deadline before the handler can replace it.
    -- dispatchAt uses the earliest raw time of the previous sample.
    -- Rounding the deadline itself can lose a dispatch at equality.
    local activeBy = lastClose and closeBy + Report.WINDOW_TAIL or lastReadBy + Report.WINDOW_TIMEOUT
    if e.e == "UNIT_SPELLCAST_SENT" then snapshot = e == replacement and successor.cast or nil end
    active = math.max(history.readAt, dispatchAt(e, previous, snapshot))
    local sample = history.sample[e]
    if sample then active = math.max(active, previousTick(earliestTime(sample), 2 * ONE_MS + slack)) end
    if not canDispatch(active, activeBy) then return end
    if lastClose then
      closeBy = math.min(closeBy, latestTime(e.t))
    end
    if e.e == "LOOT_CLOSED" then
      closingRead, closeEvent = history.lastRead, e
      closingStart = lastStart and lastStart.clock
      history.lastClose[w] = e
      closed, lastClose, deadline = true, e.t, e.t + Report.WINDOW_TAIL
      -- After the window Log, Capture:Event timestamps the general ring
      -- before LOOT_CLOSED reads lastCloseAt. Allow one tick per read.
      -- Bound all three calls from dispatch as well as the two from
      -- Log. A rounded Log cannot grant a second rounding allowance.
      closeBy = math.min(nextTick(activeBy, 3 * ONE_MS), nextTick(latestTime(e.t), 2 * ONE_MS))
      extensions = extensions + 1
      local rounding = 4 * (adjacent(activeBy, 1) - activeBy)
      span = span + Report.WINDOW_TAIL + 3 * ONE_MS + rounding
      closeRead, closeClock, finalRead = nil, nil, nil
      if lastStart then lastStart.afterClose = false end
      anchor = math.max(history.readAt, earliestTime(e.t))
      local logged = history.sample[e]
      if logged then
        anchor = math.max(anchor, earliestTime(logged))
        closeBy = math.min(closeBy, nextTick(latestTime(logged), ONE_MS))
      end
      history.expiryAge = history.lastRead and history.lastRead.channelAge
    elseif e.e == "UNIT_SPELLCAST_SENT" then
      if channelAfter(w.cast, e.t) then return end
      if lastClose and snapshot then
        closeBy = math.min(closeBy, latestTime(snapshot.t))
      end
      history.sentInWindow[session(w)] = true
      firstSent = firstSent or e.t
      sent, lastSent, channels = true, e, {}
      castAt = math.max(previous, firstSample(e.t))
    elseif CHANNEL_PART[e.e] then
      local key = CHANNEL_PART[e.e]
      if key == "start" then
        local lower = previousTick(earliestTime(e.t), 2 * ONE_MS)
        -- The general event follows the window Log by at most one
        -- more tick. Bound all three intervals from the same START.
        if sample then lower = math.max(lower, previousTick(earliestTime(sample), 3 * ONE_MS)) end
        lastStart = { event = e, afterClose = lastClose ~= nil, earliest = math.max(earliestTime(previous), lower) }
        -- START resets the channel clock, not the active deadline.
        -- Subtract the time already witnessed on the previous channel
        -- before carrying the remainder across this and later closes.
        priorBound = history.lastRead and history.requestBounds[history.lastRead]
        local prior = history.lastRead and history.lastRead.channelAge
        if baseAge and prior then
          local first = adjacent(ageEndpoint(baseAge, 1, history.synthetic), 1)
          local last = adjacent(ageEndpoint(prior, -1, history.synthetic), -1)
          span = adjacent(span - math.max(0, last - first), 1)
        end
        baseAge = 0
        startLimit, extensions = lastClose and Report.WINDOW_TAIL or Report.WINDOW_TIMEOUT, 0
        if lastClose then span = math.min(span, Report.WINDOW_TAIL) end
        history.lastRead, history.expiryAge, history.joined = nil, nil, nil
      end
      if not channels[key] then
        -- The final read is Log. CastPart has one fewer tick available.
        local latest = math.floor(nextTick(activeBy, slack) * 1000 + 0.5) / 1000
        channels[key] = { event = e, earliest = math.max(previous, firstSample(e.t)), latest = math.min(e.t, latest) }
        -- If CastPart filled this snapshot, the preceding close must
        -- have finished before that read, even if Log ran a tick later.
        local part = snapshot and snapshot[key]
        -- sameCast can prove acquisition even at the opening tick.
        if part and (lastSent or part.t > w.t0 or gained[part]) then
          if part.t < previous then return end
          if lastClose then
            closeBy = math.min(closeBy, latestTime(part.t))
          end
          -- SENT replaces the cast but does not reset lastChannel.
          if key == "start" then lastStart.part = part end
        end
      end
      if key == "start" then
        lastStart.clock = startClock(lastStart, history)
        lastStart.clock.observed = lastStart.clock.lower
        history.channelStarts[e] = lastStart.clock
        -- The first intervening START followed the previous
        -- read. A later read can still narrow this clock.
        if priorBound then priorBound.beforeStart = lastStart.clock end
        -- The first GetTime in the handler records lastChannel.
        if not constrain(lastStart.clock, 0, nextTick(activeBy, ONE_MS)) then return end
      end
    elseif lootRead(e.e) then
      if sent and not closed then return end
      local latestRead = nextTick(activeBy, ONE_MS)
      if closed then latestRead = math.min(latestRead, repeatDeadline(latestOpening(w, history), Report.SAME_WINDOW_SECONDS)) end
      if i > 1 and not repeatChannel(e, previous, lastStart, history, latestRead) then return end
      if i > 1 and history.readAt > latestRead then return end
      if lastClose and not ageFits(e.channelAge, activeBy) then return end
      if i > 1 and not readFitsDeadline(history, lastStart, lastClose, closeRead, e.channelAge, activeBy) then return end
      if closed then
        if not possibleRepeat(w, e, lastStart, history) then return end
        local by = repeatDeadline(latestOpening(w, history), Report.SAME_WINDOW_SECONDS)
        closeBy = math.min(closeBy, by)
        history.joinedAt = history.readAt
        if e.channelAge then history.joined = { read = e, at = history.readAt } end
      end
      local current = readSources(e)
      if not joinSources(seen, current) then return end
      for _, key in ipairs(current) do seen[#seen + 1] = key end
      closed, sent = false, false
      -- The opening read uses WindowFor's time, not the later Log time.
      if i > 1 then
        local clock = lastStart and lastStart.clock or history.clock
        local readBy = latestReading(history.readAt, latestTime(e.t), e.channelAge, clock, history.synthetic)
        history.requestBounds[e] = { low = history.readAt, high = math.min(readBy, latestRead),
          clock = clock, minimum = clock.minimum }
        lastRequest = history.requestBounds[e]
        lastRequest.dispatch = history.readFloor
        if lastClose then
          closeBy = math.min(closeBy, readBy)
          -- A later repeat can narrow the time of the first repeat
          -- after this close. Only its own clock can do that.
          if not closeRead then
            closeRead, closeClock = e, clock
            -- This read follows the close. Its tail can shorten the
            -- inherited age limit, but can never extend that limit.
            local age = e.channelAge
            if age and (not baseAge or age + Report.WINDOW_TAIL < baseAge + span) then
              baseAge, span = age, Report.WINDOW_TAIL
              startLimit, extensions = span, 0
            end
          end
          if clock == closeClock then
            finalRead = e
            closeBy = latestReading(anchor, closeBy, closeRead.channelAge, clock, history.synthetic)
          end
          if lastStart and lastStart.afterClose then closeBy = math.min(closeBy, clock.upper) end
        else
          baseAge = e.channelAge
          anchor, history.expiryAge = history.readAt, e.channelAge
          timeoutRead = e
          lastReadBy = math.min(readBy, latestRead)
          deadline = math.max(previous, e.t - ONE_MS) + Report.WINDOW_TIMEOUT
        end
      end
    end
    previous = history.sample[e] or e.t
  end
  -- A late Log can follow expiry by a tick, but the last dispatch
  -- must have been active. A "next" ending needs another dispatch
  -- after that Log, before WindowFor can split the record.
  local activeBy = lastClose and closeBy + Report.WINDOW_TAIL or lastReadBy + Report.WINDOW_TIMEOUT
  if w.ended == "next" then
    if not successor then return end
    local read = successor.ev[1]
    local prior = math.max(previous, history.sample.before[read] or 0)
    local at = math.max(history.readAt, dispatchAt(read, prior), previousTick(earliestTime(successor.t0)))
    if not canDispatch(at, activeBy) then return end
  end
  local untilTime = math.max(previous, deadline - HALF_MS)
  if lastClose then
    -- Only a dispatch strictly after expiry can go unlogged.
    local after = adjacent(anchor + Report.WINDOW_TAIL, 1)
    untilTime = math.max(untilTime, math.floor(after * 1000 + 0.5) / 1000)
  end
  if w.ended == "next" or w.ended == nil then untilTime = math.huge end
  local openingUntil = firstSent and firstSent + HALF_MS or untilTime
  if w.cast and not channelsMatch(w.cast, openingParts, w.t0, openingUntil) then return end
  local renewal
  if successor then
    if previous > successor.t0 or channelAfter(w.cast, successor.t0) then return end
    -- Only a new session can forget the last SENT or turn the clock back.
    local nextCast = successor.cast and successor.cast.t
    if castAt and (not nextCast or nextCast < castAt) then return end
    if w.cast and nextCast and nextCast > w.cast.t and channelAfter(w.cast, nextCast) then return end
    -- An earlier cast would already be visible in this window, including
    -- the time it continued logging after its last close.
    if w.ended == "next" or (nextCast and nextCast < untilTime) then
      if not sameCast(w.cast, lastSent, successor, channels, untilTime, gained, history.sample) then return end
      -- Share the limit unless a pause could hide a newer SENT.
      if nextCast then
        renewal = possibleRenewal(w, nextCast, lastSent, history)
        local sourceCast = lastSent or w.cast
        if renewal then
          history.renewal[renewal] = successor.cast
          history.origin[successor.cast] = successor.cast
        else
          history.origin[successor.cast] = history.origin[sourceCast] or sourceCast
        end
      end
    end
  end
  if w.ended == "next" then
    -- Dispatch precedes WindowFor, Log and the general ring. Bound
    -- the whole sequence to avoid granting extra rounding at each step.
    local read = successor.ev[1]
    local sample = history.sample[read]
    if sample and not withinTicks(activeBy, earliestTime(sample), 3 * ONE_MS) then return end
    if lastClose and not ageFits(successor.ev[1].channelAge, activeBy) then return end
    if not readFitsDeadline(history, lastStart, lastClose, closeRead, successor.ev[1].channelAge, activeBy) then
      return
    end
    local earlier = earliestOpening(w, history)
    if not channelContinues(w, successor, lastStart, history) then return end
    -- WindowFor follows dispatch by at most one clock read. Keep
    -- this bound for repeats, receipts and expiry of the next window.
    history.nextBy = math.min(latestTime(successor.t0), nextTick(activeBy, ONE_MS))
    -- A later START may push WindowFor past the last permitted
    -- tick even when the rounded Log and elapsed age each fit.
    if earliestOpening(successor, history) > history.nextBy then return end
    -- Probe:SameWindow. Without a possible source change, only a
    -- cast while open or the two-second rule after a close can split.
    if #seen == 0 or #readSources(successor.ev[1]) == 0 then
      if closed and not possibleSplit(w, successor, lastStart, earlier, history) then return end
      if closed and not lastSent and not renewal then history.split[w] = true end
      if not closed and not sent then return end
    end
    if lastClose then
      -- Window and receipt tails both start at lastCloseAt. A successor
      -- may receive a copy up to the latest possible close deadline.
      closeBy = math.min(closeBy, latestTime(successor.t0))
      local start = lastStart and lastStart.afterClose and lastStart.clock
      return { closed = closingRead, before = closingStart, following = closeRead or read, start = start,
        first = anchor, last = closeBy }
    end
    local first = firstOpening(successor, history.clock)
    if sample then first = math.max(first, previousTick(earliestTime(sample), 2 * ONE_MS)) end
    first = rejoinFloor(successor, history, first)
    return { first = first, last = history.nextBy }
  end
  if successor then
    local duration = lastClose and Report.WINDOW_TAIL or Report.WINDOW_TIMEOUT
    -- A repeat after close can still narrow the original START.
    -- Re-evaluate the read that preceded the close before expiring it.
    if history.expiryAge then
      local clock = lastStart and lastStart.clock or history.clock
      anchor = earliestReading(anchor, latestTime(previous), history.expiryAge, clock, history.synthetic)
    end
    local expiry = anchor + duration
    local gap = math.max(earliestTime(previous), history.readAt, adjacent(expiry, 1))
    if latestTime(successor.t0) < gap then return end
    -- A new cast cannot inherit a logged START from an older one.
    -- Allow a part gained at the successor opening itself.
    local nextStart = successor.cast and successor.cast.start
    local replaced = false
    if nextStart and (nextStart.t < successor.t0 or
      (nextStart.t == successor.t0 and not gainedAtOpening(successor, "start", nextStart, history.sample))) then
      if lastSent then
        replaced = not channels.start or not sameCast(w.cast, lastSent, successor, channels, 0, {}, history.sample)
      else
        local old = w.cast and w.cast.start
        replaced = not old or not sameCast(w.cast, nil, successor, channels, 0, {}, history.sample)
      end
    end
    if not channelContinues(w, successor, lastStart, history, gap, replaced) then return end
    -- The successor must open after expiry even if it inherits the
    -- channel and no new START took place in the gap.
    history.clock.arrival = gap
  else
    history.clock = {}
  end
  -- An open window would have ended as "next" on the following read.
  -- A tail or timeout must already have expired by then.
  if successor and (w.ended == nil or successor.t0 < deadline - HALF_MS) then return end
  if w.ended == "timeout" and not lastClose then
    -- The receipt list can still grow after event logging stopped.
    local expires = math.max(anchor + Report.WINDOW_TIMEOUT, active)
    local latestExpiry = lastReadBy + Report.WINDOW_TIMEOUT
    local after = firstAfterExpiry(w, successor, lastSent, openingParts, channels, history.sample)
    if after < math.huge then latestExpiry = math.min(latestExpiry, adjacent(after, -1)) end
    history.deadlines[w] = latestExpiry
    if latestExpiry < expires then return end
    return { first = expires, last = latestExpiry, timeout = expires, timeoutRead = timeoutRead }
  end
  if (w.ended == "tail" and lastClose) or w.ended == nil then return {} end
end

local function sameReceipt(r, e)
  return r and r.t == e.t and r.itemID == e.itemID and r.count == e.count
end

-- Probe:Receipt copies a prefix of later own messages. A timestamp at
-- the cutoff can group messages from either side of the actual instant.
-- When the buffer is full, any missing message within the latest cutoff
-- could also be a dropped receipt (Probe.MAX_RECEIPTS).
local function laterMessages(ws, i, through, latest, forced, period, history)
  local messages, required = {}, 0
  local w = ws[i]
  -- A legacy pause after SENT may hide a new channel. Only use
  -- the shared clock to exclude a copy when no window
  -- in this login recorded SENT. A cast after expiry is too late.
  local direct = not history.sentInWindow[session(w)]
  local past = false
  local function receiptStart(clock)
    return math.max(clock.lower or 0, clock.observed or 0, clock.backward or 0)
  end
  local function observe(e)
    if direct and (history.closeAt[e] or 0) > latest then past = true end
    if e.e == "UNIT_SPELLCAST_CHANNEL_START" then
      local start = history.channelStarts[e]
      if (start.receiptUpper or start.gapEnd or start.upper) <= through then required = #messages end
      if direct and receiptStart(start) > latest then past = true end
      return
    end
    local bound = history.requestBounds[e]
    if not bound then return end
    -- Later readings can narrow the clock after this request
    -- was logged. Compare the final bounds even across a START.
    if not bound.receiptBy then
      local upper = bound.clock.receiptUpper
      local timing = upper and { upper = upper } or bound.clock
      bound.receiptBy = latestReading(bound.low, bound.high, e.channelAge, timing, history.synthetic)
      if direct then
        local clock = { lower = receiptStart(bound.clock), minimum = bound.minimum }
        local first = math.max(bound.ordered or 0, bound.openFloor or 0, bound.low)
        bound.receiptFrom = earliestReading(first, bound.high, e.channelAge, clock, history.synthetic)
      end
    end
    if bound.receiptBy <= through then required = #messages end
    if direct and bound.receiptFrom > latest then past = true end
  end
  for j = i + 1, #ws do
    local later = ws[j]
    if session(later) ~= session(w) or earliestTime(later.t0) > latest then break end
    for _, e in ipairs(later.ev) do
      if period.following then observe(e) end
      if not past and e.e == "CHAT_MSG_LOOT" and e.mine and e.itemID and earliestTime(e.t) <= latest then
        messages[#messages + 1] = e
        if e == forced or latestTime(e.t) <= through then
          required = #messages
          if e == forced then forced = nil end
        end
      end
    end
  end
  if forced then return end
  return messages, required
end

-- Own messages match the beginning. Only a timeout can leave
-- unmatched gap receipts before the copies from later windows.
local function receiptsComplete(ws, i, period, history)
  local w, successor = ws[i], ws[i + 1]
  if successor and session(successor) ~= session(w) then successor = nil end
  local through, timeout, latest = period.first, period.timeout, period.last
  if timeout then
    -- The last read preceded the first subsequent START in this
    -- window. A later age can narrow that START even when the
    -- read itself had no channel age. Bound expiry before checking
    -- either gap receipts or copies from later windows.
    local start = history.requestBounds[period.timeoutRead].beforeStart
    if start then latest = math.min(latest, start.receiptUpper + Report.WINDOW_TIMEOUT) end
  end
  -- Earlier receipt copies can limit the requests in this timeout.
  if timeout and not timeoutFits(w, history.sample.timeout, timeout, latest, history) then return false end
  -- A later window on the same channel can narrow the earliest
  -- possible time of the last read before this close. The close
  -- followed it even if both timestamps round to the same value.
  -- START resets the last read without moving the close before it.
  if period.before then through = math.max(through, period.before.lower) end
  local read = period.closed
  if read and read.channelAge then
    local bound = history.requestBounds[read]
    local clock = { lower = bound.clock.lower, minimum = bound.minimum }
    through = earliestReading(through, latest, read.channelAge, clock, history.synthetic)
  end
  -- The close preceded the first repeat, or the next opening
  -- if no repeat joined. A new START also followed the close.
  if period.start then latest = math.min(latest, period.start.upper) end
  local following = period.following
  if following and following.channelAge then
    local clock = history.requestBounds[following].clock
    latest = latestReading(through, latest, following.channelAge, clock, history.synthetic)
  end
  if through and through > latest then return false end
  local first, last, previous = 1, #w.receipts, w.t0
  local risk = history.risk
  history.risk = nil
  if last > RECEIPT_CAP then return false end
  local forced = history.copyThrough
  history.copyThrough = nil
  for _, r in ipairs(w.receipts) do
    if r.t < previous then return false end
    previous = r.t
  end
  for _, e in ipairs(w.ev) do
    if e.e == "CHAT_MSG_LOOT" and e.mine and e.itemID then
      if not sameReceipt(w.receipts[first], e) or e == risk then return false end
      first = first + 1
      if e == forced then forced = nil end
    end
  end
  if w.ended ~= "timeout" and w.ended ~= "next" then return first > last and not forced end
  through, latest = through + Report.RECEIPT_TAIL, latest + Report.RECEIPT_TAIL
  local messages, required = laterMessages(ws, i, through, latest, forced, period, history)
  if not messages then return false end
  local gapEnd = first - 1
  if timeout then
    local from = w.ev[#w.ev].t
    local untilTime = successor and successor.t0 or math.huge
    while gapEnd < last do
      local t = w.receipts[gapEnd + 1].t
      if t < from or t > untilTime or latestTime(t) <= timeout or earliestTime(t) > latest then break end
      gapEnd = gapEnd + 1
    end
  end
  -- A receipt and the next opening may have rounded together. Try
  -- each possible division, in order, across at most 30 receipts.
  -- Check shorter prefixes too. A full buffer can have filled up
  -- just before the successor supplied an identical message.
  local copies
  for n = last - gapEnd, math.min(#messages, last - first + 1) do
    -- Expiry is strictly before the first receipt logged in the gap.
    -- That same expiry also limits the last gap row or later copy.
    local cutoff, matches = latest, true
    if last - n >= first then
      local beforeGap = adjacent(latestTime(w.receipts[first].t), -1)
      cutoff = math.min(cutoff, beforeGap + Report.RECEIPT_TAIL)
      matches = earliestTime(w.receipts[last].t) <= cutoff
    end
    -- Only after separating out any gap receipts do we know
    -- whether a full buffer could have lost the next copy.
    for k = 1, n do
      if not sameReceipt(w.receipts[last - n + k], messages[k]) then matches = false; break end
    end
    if matches and last == RECEIPT_CAP and messages[n + 1] and earliestTime(messages[n + 1].t) <= cutoff then
      -- An intervening window that did not get this copy proves
      -- the earlier tail ended before the message. Otherwise it may
      -- have been dropped. Check against the next record's matches.
      history.risk = history.risk or messages[n + 1]
    end
    if matches and n >= required then copies = n end
  end
  -- Prefer the longest valid prefix. Otherwise an opening and its
  -- first receipt can be mistaken for a second, independent receipt.
  if not copies then return false end
  -- Even the longest valid copy sequence leaves these receipts in
  -- the gap. Their dispatch was strictly after timeout.
  if timeout and last - copies >= first then
    local beforeGap = adjacent(latestTime(w.receipts[first].t), -1)
    history.deadlines[w] = math.min(history.deadlines[w], beforeGap)
  end
  -- With room left in the buffer, the first uncopied message
  -- arrived strictly after the receipt tail. Invert the addition
  -- before comparing the earlier window's selected requests.
  if timeout and last < RECEIPT_CAP and messages[copies + 1] then
    local at = latestTime(messages[copies + 1].t)
    local by = adjacent(previousTick(at, Report.RECEIPT_TAIL, true), -1)
    history.deadlines[w] = math.min(history.deadlines[w], by)
  end
  -- For a closed window the receipt tail begins at the close,
  -- including when another window opens before the tail expires.
  local close = history.lastClose[w]
  if copies > 0 then
    local lower = previousTick(earliestTime(w.receipts[last].t), Report.RECEIPT_TAIL, true)
    if close then
      history.closeAt[close] = math.max(history.closeAt[close] or 0, lower)
    end
    if w.ended == "next" then
      -- The successor opened at or after the close. Without a
      -- close, its opening was itself the end of this window.
      history.openAfter[successor] = lower
    end
  end
  for k = 1, copies do
    if messages[k] == risk then return false end
  end
  -- Every intervening window ended at least as late as this one.
  history.copyThrough = messages[copies]
  return true
end

-- Probe.EVENTS, Probe.UNIT_EVENTS and the two unfiled verdicts.
-- Unknown strings in damaged data are not safe to echo as names.
local generalEventName
do
  local recorded = {
    LOOT_READY = true, LOOT_OPENED = true, LOOT_SLOT_CLEARED = true, LOOT_CLOSED = true,
    CHAT_MSG_LOOT = true, ITEM_PUSH = true, BAG_UPDATE_DELAYED = true, SKILL_LINES_CHANGED = true,
    CHAT_MSG_SKILL = true, ZONE_CHANGED_NEW_AREA = true, ZONE_CHANGED = true, PLAYER_EQUIPMENT_CHANGED = true,
    GET_ITEM_INFO_RECEIVED = true, PLAYER_REGEN_DISABLED = true, PLAYER_REGEN_ENABLED = true,
    UI_ERROR_MESSAGE = true, ADDON_ACTION_FORBIDDEN = true, ADDON_ACTION_BLOCKED = true,
    ADDON_RESTRICTION_STATE_CHANGED = true, CHAT_MSG_ADDON = true,
    CATCH_CONFIRMED = true, CATCH_UNCONFIRMED = true,
  }
  function generalEventName(e)
    if type(e) ~= "table" then return "(damaged event)" end
    if recorded[e.e] or CHANNEL_PART[e.e] or SPELL_EVENT[e.e] then return e.e end
    return "UNKNOWN"
  end
end

local function windows(out, cap, spells, indices, damaged)
  -- Keep a sum as non-overlapping doubles, smallest first. FastTwoSum
  -- recovers the remainder of each addition exactly. A later START
  -- can turn a remainder below half a step into a missed deadline.
  local function add(parts, value)
    local n = 0
    for i = 1, #parts do
      local small = parts[i]
      if math.abs(value) < math.abs(small) then value, small = small, value end
      local sum = value + small
      local remainder = small - (sum - value)
      if remainder ~= 0 then n = n + 1; parts[n] = remainder end
      value = sum
    end
    if value ~= 0 then n = n + 1; parts[n] = value end
    for i = #parts, n + 1, -1 do parts[i] = nil end
  end

  local function greater(a, b)
    local diff = { unpack(a) }
    for _, part in ipairs(b) do add(diff, -part) end
    return (diff[#diff] or 0) > 0
  end

  -- START must leave room for every preceding channel. Subtract
  -- their exact sum before rounding down to a possible opening.
  local function openingLimit(latest, elapsed)
    local parts = { latest }
    for _, part in ipairs(elapsed) do add(parts, -part) end
    -- Cancellation can leave a whole opening tick in a smaller
    -- part. Combine the parts again before rounding down.
    add(parts, 0)
    local at = parts[#parts] or 0
    if at > 0 and (parts[#parts - 1] or 0) < 0 then at = adjacent(at, -1) end
    return at
  end

  -- Find the first attainable duration on the earlier reading's
  -- time grid. At most four terms contribute a fractional step.
  local function duration(parts, step, inclusive)
    if step <= 0 then return parts end
    local whole, fraction = {}, {}
    for _, part in ipairs(parts) do
      local tail = math.fmod(part, step)
      add(whole, part - tail)
      add(fraction, tail)
    end
    while (fraction[#fraction] or 0) > 0 do add(whole, step); add(fraction, -step) end
    while not greater(fraction, { -step }) do add(whole, -step); add(fraction, step) end
    if #fraction == 0 and not inclusive then add(whole, step) end
    return whole
  end

  -- SameWindow compares a rounded subtraction to two seconds.
  -- Exactly halfway to the next double still rounds to two.
  local limit = Report.SAME_WINDOW_SECONDS
  local deadline = { (adjacent(limit, 1) - limit) / 2, limit }

  -- The rounded age need not equal the elapsed duration. The
  -- rejoin has to leave room for the preceding channels even if
  -- subtraction rounded down. Round the implied START up.
  local function budgetStart(at, spent)
    local parts = { at }
    for _, part in ipairs(spent) do add(parts, part) end
    for _, part in ipairs(deadline) do add(parts, -part) end
    -- Cancellation can make a retained remainder larger than a
    -- step of the new total. Sum the parts again before rounding.
    add(parts, 0)
    local low = parts[#parts] or 0
    if low > 0 and (parts[#parts - 1] or 0) > 0 then low = adjacent(low, 1) end
    return low
  end

  -- A tiny early reading and a late one can be many orders of
  -- magnitude apart. Even one step of the later clock can contain
  -- too many earlier alignments. Charge only repeated observations.
  local revisits, startLimited = Report.START_LIMIT, false

  -- For every read, try the recorder's actual subtraction at
  -- a common START. When the earliest possible read is already
  -- too old, no earlier START can reach it. Advance directly to
  -- the inverse bound, then recheck the preceding observations.
  local function commonStart(reads, lower, upper)
    -- One possible timestamp satisfies adjacent identical reads.
    -- Keep all events in the report, but revisit the constraint
    -- only once when a later observation shifts START.
    local a, b = reads[#reads - 1], reads[#reads]
    if reads.start and a and a.low == b.low and a.high == b.high and a.age == b.age and a.oldest == b.oldest
        and a.saved == b.saved and (not a.spent or not b.spent or a.spent == b.spent) then
      reads[#reads] = nil
      -- A close between equal reads can make just one a rejoin.
      -- Retain that deadline. Reuse the earlier witness only if
      -- it fits the stronger constraint as well.
      a.spent = a.spent or b.spent
      local origin = reads.inherited and reads[1].at or reads.start
      if reads.start >= lower and (not a.spent or budgetStart(a.at, a.spent) <= origin) then
        return reads.start <= upper
      end
    end
    local start = math.max(reads.start or 0, lower)
    -- Until all reads can reach their youngest ages, a fixed
    -- timestamp floor can still force two subtractions together.
    -- Only the alignments beyond those floors repeat every step.
    local last = reads[#reads]
    if last.low - start > last.age then
      reads.free = math.max(reads.free or 0, channelBound(last.low, last.age, false))
    end
    local first = math.max(start, reads.free or 0)
    local period = adjacent(last.high, 1) - last.high
    local i = start == reads.start and #reads or 1
    while i <= #reads do
      if start > upper then return false end
      local row = reads[i]
      if row.checked then
        if revisits <= 0 then startLimited = true; return false end
        revisits = revisits - 1
      end
      row.checked = true
      -- The smallest positive difference can only grow as START
      -- advances. Do not walk through a grid too coarse for this age.
      if start > 0 and row.oldest > 0 and adjacent(start, 1) - start > row.oldest then return false end
      -- The writer may have rounded an age, but it cannot give
      -- one raw difference two distinct saved values. Retain the
      -- earliest attainable sequence for this trial START.
      local prior = reads[i - 1]
      -- Distinct ages require distinct read times. If both
      -- subtractions are exact on the START grid, even the widest
      -- allowed gap must span a tick of the earlier read. This
      -- rules out tiny conflicts without walking through STARTs.
      if prior and row.saved > prior.saved and start > 0 and row.oldest > 0 then
        local grid = adjacent(start, 1) - start
        local oldest = math.max(row.oldest, prior.oldest)
        if grid >= adjacent(oldest, 1) - oldest then
          local firstRead = math.max(prior.low, start + prior.age)
          if row.oldest - prior.age < adjacent(firstRead, 1) - firstRead then return false end
        end
      end
      local low = prior and math.max(row.low, prior.at) or row.low
      local age = row.age
      local retry = prior and prior.retry
      if prior and row.saved > prior.saved and prior.raw >= age then
        age = adjacent(prior.raw, 1)
        -- A later START can lower the preceding subtraction while
        -- its timestamp stays fixed. Then this read may fit one
        -- step earlier. Retain the first such change in the chain.
        if prior.raw > prior.age then
          local change = channelBound(prior.at, adjacent(prior.raw, -1), false)
          retry = math.min(retry or change, change)
        end
      end
      local at = math.max(low, start + age)
      if at - start < age then
        at = adjacent(at, 1)
      elseif at > low then
        local earlier = adjacent(at, -1)
        if earlier - start >= age then at = earlier end
      end
      local later = start
      -- A different opening only helps if its deadline actually
      -- excluded a possible rejoin. Later rows may never be reached.
      local missed = reads.by and row.spent and at > reads.by and at <= row.high
      if missed then reads.missed = true end
      if at > row.high or missed then
        if not retry then return false end
        later = retry
      else
        if at - start > row.oldest then later = channelBound(at, row.oldest, false) end
        if row.spent then
          local needed = budgetStart(at, row.spent)
          if reads.inherited then
            -- Only time since the opening counts. An intermediate
            -- age can fix the alignment of START, ruling out an
            -- otherwise possible opening at the required time.
            if needed > reads[1].high then
              if not retry then return false end
              later = retry
            elseif needed - start > reads[1].oldest then
              later = math.max(later, channelBound(needed, reads[1].oldest, false))
            end
          else
            later = math.max(later, needed)
          end
        end
        if retry then later = math.min(later, retry) end
      end
      if later > start then
        -- All earlier clock steps divide the latest one. After
        -- one full step the same offsets repeat. Crossing into a
        -- coarser clock can only remove possible timestamps.
        if later - first > period then return false end
        start, i = later, 1
      else
        row.at, row.raw, row.retry = at, at - start, retry
        i = i + 1
      end
    end
    reads.start = start
    return true
  end

  local function copyReads(reads)
    local trial = {}
    for i, row in ipairs(reads) do
      trial[i] = { low = row.low, high = row.high, age = row.age, oldest = row.oldest,
        saved = row.saved, spent = row.spent, checked = true }
    end
    return trial
  end

  -- The last rejoin leaves the least time for completed channels.
  -- For each one, allow all remaining time plus its own lower bound.
  -- If even that is too little, no choice of the other STARTs helps.
  -- The first feasible START usually fits without another search.
  local function fitsRemainder(costs, elapsed)
    for _, cost in ipairs(costs) do
      local reads = cost.reads
      local spent = { unpack(elapsed) }
      for _, part in ipairs(cost.before) do add(spent, part) end
      for _, part in ipairs(cost.after) do add(spent, -part) end
      local tail = reads[#reads]
      local origin = cost.inherited and reads[1].at or reads.start
      if budgetStart(tail.at, spent) > origin then
        local trial = copyReads(reads)
        trial.inherited, trial.free = cost.inherited, reads.free
        trial[#trial].spent = spent
        if not commonStart(trial, reads.start, reads.upper) then return false end
      end
    end
    return true
  end

  local function lastRejoin(w, history)
    local closed, last = false, 0
    for i, e in ipairs(w.ev) do
      if e.e == "LOOT_CLOSED" then
        closed = true
      elseif history.requestBounds[e] then
        if closed and e.channelAge then last = i end
        closed = false
      end
    end
    return last
  end

  -- Before discarding a channel, find its earliest attainable
  -- final read. A later START can separate two distinct ages on
  -- an earlier tick. Retrying consumes the same shared budget.
  local function earliestTail(reads, low, upper)
    local tail = reads[#reads]
    local at = tail.at
    while tail.retry and at > tail.low do
      reads.start, tail.high = nil, adjacent(at, -1)
      if not commonStart(reads, low, upper) then break end
      at = tail.at
    end
    return at
  end

  -- When a later START might separate two ages, the earliest
  -- bounds alone are not a witness. Test this particular opening
  -- with every rejoin capped at its deadline. The next channel
  -- needs only the earliest attainable final timestamp.
  local function fitsOpening(channels, last, opening, by)
    local after, constrained = opening, false
    for i = 1, last do
      local reads = channels[i]
      if not reads.inherited and after > reads.upper then return false, constrained end
      if reads.start then
        local trial = copyReads(reads)
        trial.by, trial.inherited, trial.free = by, reads.inherited, reads.free
        local low = reads.inherited and reads.start or math.max(after, reads.start)
        if not commonStart(trial, low, reads.upper) then return false, constrained or trial.missed end
        if i < last then after = earliestTail(trial, low, reads.upper) end
        if startLimited then return false end
        constrained = constrained or trial.missed
      end
    end
    return true
  end

  -- Separate extrema can describe incompatible timelines. A
  -- rejoin after a replacement must fit one opening and a chain
  -- of STARTs, each following the last read of its predecessor.
  local function chainFits(channels, opening, openingBy)
    -- A START after the last rejoin still has to follow it.
    -- Only the reads tagged with spent have a rejoin deadline.
    local last, charge = #channels, 0
    if last == 0 or (last == 1 and not channels[1].inherited) then return true end
    for _, reads in ipairs(channels) do charge = charge + #reads + 1 end
    -- Move the opening only when a rejoin requires it. Each move
    -- must either settle the chain or shift a START and consume
    -- retries from the same bounded search.
    while opening <= openingBy do
      local nextStart, needed = opening, opening
      -- Keep the concrete times alongside the optimistic bounds.
      -- A possible earlier read only matters if these times fail
      -- a deadline or place one START before the previous read.
      local actual, firstStart = opening, openingBy
      for i = 1, last do
        local reads = channels[i]
        if reads.inherited then
          -- This START came before the opening. It is the first
          -- read, not START, that has to move with the deadline.
          local first = reads[1]
          if opening > first.high then return false end
          if opening > first.at then
            local lower = math.max(reads.start, channelBound(opening, first.oldest, false))
            first.low, reads.start = opening, nil
            if opening - lower > first.age then
              reads.free = math.max(reads.free or 0, channelBound(opening, first.age, false))
            end
            if not commonStart(reads, lower, reads.upper) then return false end
          end
          firstStart = first.at
          if firstStart > openingBy then return false end
          needed = firstStart
        else
          if nextStart > reads.upper then return false end
          if actual and actual > reads.upper then actual = nil end
        end
        if reads.start then
          if not reads.inherited then
            if nextStart > reads.start and not commonStart(reads, nextStart, reads.upper) then return false end
            if actual and actual > reads.start then actual = nil end
            -- An unconstrained opening may move up to the first
            -- START without disturbing the observed timestamps.
            firstStart = math.min(firstStart, reads.start)
          end
          for j, row in ipairs(reads) do
            local at = row.at
            if actual then
              actual = at
              if row.spent and at - firstStart > limit then actual = nil end
            end
            -- Distinct ages can sometimes separate at an earlier
            -- tick after START advances. Only use an unconditional
            -- lower bound when this alternative is still possible.
            if row.retry then
              -- Two different saved ages on one channel cannot
              -- come from a single read time, even if both events
              -- appear in the same recorded millisecond.
              local before = nextStart
              if j > 1 and row.saved > reads[j - 1].saved then
                before = before > 0 and adjacent(before, 1) or math.ldexp(1, -1074)
              end
              local low = math.max(before, row.low)
              at = math.max(low, reads.start + row.age)
              if at > low and adjacent(at, -1) - reads.start >= row.age then
                at = adjacent(at, -1)
              end
            end
            nextStart = at
            if row.spent and at - needed > limit then needed = channelBound(at, limit, false) end
          end
        end
      end
      if actual then return true end
      if needed <= opening then
        local by = repeatDeadline(opening, limit)
        local fits, constrained = fitsOpening(channels, last, opening, by)
        if fits then return true end
        -- Only a deadline that narrowed a read up to the failure
        -- can help. A later rejoin cannot change an earlier START.
        if not constrained then return false end
        -- A later opening cannot help until its deadline admits
        -- at least one more timestamp.
        needed = channelBound(adjacent(by, 1), limit, false)
      end
      if needed > openingBy then return false end
      if revisits < charge then startLimited = true; return false end
      revisits = revisits - charge
      opening = needed
    end
    return false
  end

  -- A later rejoin can move START onto a coarser clock.
  -- Check every reading against one attainable START.
  local function channelLength(e, bound, floor, inherited, synthetic, opened, previous, spent, openingBy)
    local lower = math.max(bound.clock.observed, bound.clock.lower)
    local clock = { lower = lower, minimum = bound.minimum, tie = bound.clock.tie }
    local context = { clock = clock, synthetic = synthetic }
    local age = clockAge(e.channelAge, -1, context)
    local oldest = clockAge(e.channelAge, 1, context)
    if age > oldest then return nil end
    local upper = bound.clock.gapEnd or bound.clock.upper
    local row = { low = math.max(bound.low, floor), high = bound.high,
      saved = e.channelAge, age = age, oldest = oldest }
    previous[#previous + 1] = row
    if spent then
      row.high = math.min(row.high, repeatDeadline(openingBy, limit))
      row.spent = spent
    end
    previous.upper = upper
    if not commonStart(previous, lower, upper) then return nil end
    local right, rightTie = ageError(age, -1, bound.high, clock)
    local origin = inherited and math.max(opened, previous[1].low) or clock.lower
    local step = origin > 0 and adjacent(origin, 1) - origin or 0
    if inherited then
      -- This is a lower bound. commonStart has already checked
      -- that all the observed ages can coexist. fitsRemainder
      -- checks their alignment with later channels' deadlines.
      local first = previous[1].oldest
      local left, leftTie = ageError(first, 1, previous[1].high, clock)
      return duration({ age, -first, -left, -right }, step, leftTie and rightTie)
    end
    return duration({ age, -right }, step, rightTie)
  end

  -- A later dispatch can move the earliest possible close. Replay
  -- the readings only after those limits are known. A replacement
  -- can move START later, but never erase an earlier dispatch.
  local function closeFloors(ws, history)
    -- Even the first read in the next window had to dispatch
    -- before expiry if it split this one. Resolve every channel
    -- first, since a later age can move an earlier read forward.
    local split
    for i = #ws, 1, -1 do
      local w = ws[i]
      local dispatch = w.ended == "next" and split or 0
      local joined, repeatAt, repeatRead, afterStart = 0
      split = 0
      for j = #w.ev, 1, -1 do
        local e = w.ev[j]
        local bound = history.requestBounds[e]
        if e.e == "LOOT_CLOSED" then
          local lower = previousTick(dispatch, Report.WINDOW_TAIL, true)
          local close = math.max(history.closeAt[e] or 0, lower)
          history.closeAt[e] = close
          -- Only the first read after the close must rejoin.
          -- It follows lastCloseAt, even when a later split
          -- has moved that sample past the recorded Log.
          if repeatAt then
            -- A channel started after this close still has to run
            -- for the recorded age. Carry that time back through
            -- the split now, before visiting the preceding window.
            local boundRead = history.requestBounds[repeatRead]
            if afterStart then
              local clock = { lower = close, minimum = boundRead.minimum }
              repeatAt = earliestReading(repeatAt, boundRead.high, repeatRead.channelAge, clock, history.synthetic)
            elseif repeatRead.channelAge then
              -- The rejoin can share the opening's channel. Its
              -- age dates that START more tightly than the two
              -- seconds allowed by SameWindow alone.
              local clock = boundRead.clock
              local oldest = ageEndpoint(repeatRead.channelAge, 1, history.synthetic, clock.lower)
              local first = channelBound(math.max(repeatAt, close), oldest, false)
              clock.backward = math.max(clock.backward or 0, first)
            end
            joined = math.max(joined, repeatAt, close)
          end
          repeatAt = nil
          -- A second close resets the deadline. Its dispatch was
          -- still in the preceding tail, at most three ticks before
          -- lastCloseAt (Log, the general ring and lastCloseAt).
          dispatch = previousTick(close, 3 * ONE_MS)
        elseif history.channelStarts[e] then
          -- A later opening can date the last START even after
          -- expiry. Dispatch preceded that sample by at most one
          -- tick. Any following handler had to wait for it.
          afterStart = true
          local start = history.channelStarts[e]
          local first = math.max(start.lower, start.observed)
          first = math.max(first, start.backward or 0)
          local followed = j < #w.ev or w.ended == "next"
          dispatch = math.max(dispatch, followed and first or previousTick(first))
        elseif bound then
          local clock = { lower = math.max(bound.clock.lower or 0, bound.clock.observed or 0), minimum = bound.minimum }
          clock.lower = math.max(clock.lower or 0, bound.clock.backward or 0)
          local low = math.max(bound.low, bound.ordered or 0)
          -- A saved age may be a few ulps above the unique
          -- duration on the clock grid. Reapplying that excess on
          -- every retry would push a valid rejoin past its limit.
          local age = e.channelAge and clockAge(e.channelAge, -1, { clock = clock, synthetic = history.synthetic })
          local read = earliestReading(low, bound.high, age, clock, history.synthetic)
          if j == 1 then
            -- Use the same subtraction as Probe:SameWindow.
            -- Invert it without rounding the opening to a tick.
            if joined - bound.high > Report.SAME_WINDOW_SECONDS then return false end
            local floor = channelBound(joined, Report.SAME_WINDOW_SECONDS, false)
            bound.openFloor = math.max(bound.openFloor, floor)
            read = math.max(read, floor)
            -- A later opening can inherit the previous window's
            -- channel. Carry the opening constraint back through
            -- that shared START as well as the close dispatch.
            if age then
              local oldest = ageEndpoint(e.channelAge, 1, history.synthetic, clock.lower)
              local first = channelBound(read, oldest, false)
              bound.clock.backward = math.max(bound.clock.backward or 0, first)
            end
            split = previousTick(read)
          else
            repeatAt, repeatRead, afterStart = read, e, false
            -- Dispatch may precede WindowFor by one tick. A second
            -- dispatch in the same tail must follow the read itself.
            local followed = j < #w.ev or w.ended == "next"
            dispatch = math.max(dispatch, followed and read or previousTick(read))
          end
          bound.resolved = read
        end
      end
    end

    return true
  end

  local function orderedFloors(ws, history)
    local earliestEvent, changed = 0, false
    for i, w in ipairs(ws) do
      if i == 1 or session(ws[i - 1]) ~= session(w) then earliestEvent = 0 end
      local started
      for _, e in ipairs(w.ev) do
        local start, bound = history.channelStarts[e], history.requestBounds[e]
        if e.e == "LOOT_CLOSED" then
          earliestEvent = math.max(earliestEvent, history.closeAt[e] or 0)
        elseif start then
          started = true
          if earliestEvent > math.max(start.lower, start.observed) then changed = true end
          -- A new channel cannot start before the preceding
          -- read, even when both Logs share one millisecond.
          start.observed = math.max(start.observed, earliestEvent)
          earliestEvent = start.observed
        elseif bound and not e.channelAge then
          earliestEvent = math.max(earliestEvent, bound.openFloor or bound.dispatch or bound.low)
          if earliestEvent > bound.high then return false end
        elseif bound and e.channelAge then
          local clock = bound.clock
          local lower = clock.observed or 0
          -- Use the independent dispatch floor to avoid importing
          -- a later age through rejoinFloor.
          local floor = math.max(earliestEvent, bound.openFloor or bound.dispatch or bound.low)
          local oldest = ageEndpoint(e.channelAge, 1, history.synthetic, clock.lower)
          clock.observed = math.max(lower, channelBound(floor, oldest, false))
          if clock.observed > math.max(lower, clock.lower) then changed = true end
          -- earliestReading searches a feasible interval. Without
          -- this check it can return the end of an empty one.
          -- A later age can further constrain a recorded START.
          -- An opening on an inherited clock has no such START.
          local from = started and math.max(clock.observed, clock.lower) or clock.observed
          local original = { lower = from, minimum = bound.minimum }
          local age = clockAge(e.channelAge, -1, { clock = original, synthetic = history.synthetic })
          if floor > bound.high or bound.high - clock.observed < age then return false end
          bound.floor = floor
          local readFrom = earliestReading(floor, bound.high, age, original, history.synthetic)
          earliestEvent = math.max(earliestEvent, readFrom)
        end
        if bound and earliestEvent > bound.resolved then
          bound.ordered, changed = earliestEvent, true
        end
        earliestEvent = math.max(earliestEvent, earliestTime(history.sample[e] or e.t))
      end
    end
    return true, changed
  end

  local function windowFits(w, history)
    local elapsed, previous = {}, {}
    local beforeStart, closed, inherited
    local channels = {}
    local openingBy = latestTime(w.t0)
    local rejoin, costs = lastRejoin(w, history), {}
    for index, e in ipairs(w.ev) do
      local start, bound = history.channelStarts[e], history.requestBounds[e]
      if e.e == "LOOT_CLOSED" then
        closed = true
      elseif start then
        if index < rejoin and previous.start then
          costs[#costs + 1] = { reads = previous, before = beforeStart, after = elapsed, inherited = inherited }
        end
        beforeStart, inherited, previous = elapsed, nil, {}
        previous.upper = start.gapEnd or start.upper
        channels[#channels + 1] = previous
        -- WindowFor preceded every recorded START. The time
        -- between channels still counts towards SameWindow.
        openingBy = math.min(openingBy, openingLimit(start.gapEnd or start.upper, beforeStart))
      elseif bound and e.channelAge then
        -- The first channel can already be running. Only count
        -- the time that elapsed after WindowFor. Repeated reads
        -- of one channel all start at the same prior duration.
        if e == w.ev[1] then
          inherited, beforeStart = e.channelAge, {}
          -- Verify the subtraction now. A window may have no more
          -- readings, or a new START may replace this channel.
          previous.inherited = true
          channels[1] = previous
          if not channelLength(e, bound, bound.openFloor, nil, history.synthetic, nil, previous) then return false end
        elseif beforeStart then
          local spent = closed and beforeStart
          local length = channelLength(e, bound, bound.floor, inherited, history.synthetic, earliestTime(w.t0),
            previous, spent, openingBy)
          if not length then return false end
          local total = { unpack(beforeStart) }
          for _, part in ipairs(length) do add(total, part) end
          if greater(total, elapsed) then elapsed = total end
          if closed and greater(elapsed, deadline) then return false end
          if index == rejoin and not fitsRemainder(costs, elapsed) then return false end
        end
      end
      if bound then closed = false end
    end
    if not chainFits(channels, history.requestBounds[w.ev[1]].openFloor, openingBy) then return false end
    return true
  end

  -- Check each window as soon as possible, so a contradictory
  -- channel cannot trigger another sweep. Only a later change
  -- to one of its bounds can invalidate a completed search.
  local function channelsFit(ws, history)
    for _, w in ipairs(ws) do
      local changed = false
      for _, e in ipairs(w.ev) do
        local bound = history.requestBounds[e]
        if bound then
          local start = bound.clock.observed
          if bound.checkedStart ~= start or bound.checkedFloor ~= bound.floor
              or bound.checkedOpen ~= bound.openFloor then
            bound.checkedStart, bound.checkedFloor, bound.checkedOpen = start, bound.floor, bound.openFloor
            changed = true
          end
        end
      end
      if changed and not windowFits(w, history) then return false end
    end
    return true
  end

  -- A later close can push a rejoin forward, which in turn moves
  -- the opening that split the preceding window. Always allow two
  -- retries, even for a full recording. Charge every extra sweep for
  -- all its events so a cycle cannot keep rescanning the list.
  local function receiptFloors(ws, history)
    local events = 0
    for _, w in ipairs(ws) do events = events + #w.ev end
    local remaining = Report.timingBudget(events)
    for _ = 1, events + 1 do
      if not closeFloors(ws, history) then return false end
      local fits, changed = orderedFloors(ws, history)
      if not fits or not channelsFit(ws, history) then return false end
      if not changed then return true end
      if remaining < events then break end
      remaining = remaining - events
    end
    history.timingLimited = true
    return false
  end

  -- Keep the raw clock of each disputed handler. It may not
  -- have a matching window event. Never copy chat or item links.
  local function disputedEvents(span)
    local function value(v)
      if v == "<secret>" then return v end
      if positiveInteger(v) or v == 0 then return ("%.0f"):format(v) end
      return "unknown"
    end
    out[#out + 1] = "  disputed general events for window " .. span.window
    for i = span.first, span.last do
      local e = span.ring[i]
      local stamp = timeRecorded(e.t) and ("%.3f"):format(e.t) or "unknown"
      local line = "    GetTime " .. stamp .. " " .. generalEventName(e)
      if e.itemID ~= nil or e.e == "GET_ITEM_INFO_RECEIVED" or e.e == "CHAT_MSG_LOOT" then
        line = line .. " itemID=" .. value(e.itemID)
      end
      if e.count ~= nil then line = line .. " count=" .. value(e.count) end
      if e.qty ~= nil then line = line .. " qty=" .. value(e.qty) end
      out[#out + 1] = line
    end
  end

  local ws = list(cap.windows)
  out[#out + 1] = ("windows: %d"):format(#indices)
  -- A missing window could have used a cast or claimed a receipt. Show the evidence
  -- in its original order but make no pipeline or fishing claims across a gap.
  -- Probe numbers windows within a session. Evicting the oldest records
  -- can change the first number, but never leaves an internal gap.
  local recovered, lastSession, lastNumber = {}
  local hiddenReason, disputed
  for _, i in ipairs(indices) do
    local w = ws[i]
    if type(w) == "table" then
      local sessionID, ordinal = s(w.id):match("^(%d+)%.([1-9]%d*)$")
      local sid, n = tonumber(sessionID), tonumber(ordinal)
      if not positiveInteger(n) or not sid or sid >= 2 ^ 53 or tostring(sid) ~= sessionID then
        damaged = true
      elseif lastSession and (sid < lastSession or n ~= (sid == lastSession and lastNumber + 1 or 1)) then
        damaged = true
      end
      lastSession, lastNumber = sid, n
      local hidden
      recovered[i], hidden = recoverWindow(w)
      hiddenReason = hiddenReason or hidden
    end
    if type(w) ~= "table" or recovered[i] then damaged = true end
  end
  if not damaged then
    -- A part can be proven new (true), inherited (false) or unknown.
    -- Store the inference outside the captured tables.
    local history = { gained = {}, clock = {}, synthetic = type(list(cap.meta).synthetic) == "string" }
    history.openAfter, history.split, history.renewal = {}, {}, {}
    history.requestBounds = {}
    history.channelStarts, history.sentInWindow = {}, {}
    history.deadlines = {}
    history.origin, history.closeAt, history.lastClose = {}, {}, {}
    history.windows = ws
    history.sample = ringSamples(ws, cap.events, cap.sessions, spells)
    -- Finish the shared clocks before checking receipt copies.
    local periods = {}
    for i, w in ipairs(ws) do
      local successor = ws[i + 1]
      if successor and session(successor) ~= session(w) then successor = nil end
      periods[i] = receiptPeriod(w, successor, history)
      if not periods[i] then damaged = true; break end
    end
    if not damaged and not receiptFloors(ws, history) then damaged = true end
    if not damaged then
      -- Work back through the recorded STARTs. Each one followed
      -- the last read on the previous channel. Subtracting that
      -- read's age can tighten the previous START in turn.
      local by
      for i = #ws, 1, -1 do
        local w = ws[i]
        if not ws[i + 1] or session(ws[i + 1]) ~= session(w) then by = math.huge end
        for j = #w.ev, 1, -1 do
          local e = w.ev[j]
          local start, bound = history.channelStarts[e], history.requestBounds[e]
          if start then
            by = math.min(by, start.receiptUpper or start.gapEnd or start.upper)
            start.receiptUpper = by
          elseif bound and bound.beforeStart and e.channelAge then
            local clock = bound.clock
            local age = ageEndpoint(e.channelAge, -1, history.synthetic)
            clock.receiptUpper = math.min(clock.gapEnd or clock.upper, channelBound(by, age, true))
          end
        end
      end
      for i in ipairs(ws) do
        if not receiptsComplete(ws, i, periods[i], history) then damaged = true; break end
      end
    end
    if startLimited or history.timingLimited then
      damaged, hiddenReason = false, "timing search limit reached"
    elseif history.unresolved then
      disputed = history.disputed
      damaged, hiddenReason = false, "item request search limit reached"
    end
  end
  if damaged or hiddenReason then
    local reason = damaged and "damaged window list" or hiddenReason
    out[#out + 1] = "  (" .. reason .. ", scoring and open questions skipped)"
    for _, i in ipairs(indices) do
      -- Keep printing later windows if one recovered row contains unreadable details.
      local w = recovered[i] or ws[i]
      if type(w) ~= "table" or not pcall(windowDetails, out, w, recovered[i]) or recovered[i] then
        out[#out + 1] = ("%3d (damaged window)"):format(i)
      end
      if disputed and w.id == disputed.window then disputedEvents(disputed) end
    end
    return
  end
  local tally = { ok = 0, missed = 0, other = 0 }
  local all = {}
  for i, w in ipairs(ws) do
    all[i] = facts(w)
    if type(w.cast) == "table" and num(w.cast.t) then all[i].castKey = session(w) .. "|" .. s(w.cast.t) end
  end
  catchWindows(ws, all, spells)
  ownReceipts(ws, all)
  backReceipts(ws, all)
  settle(ws, all)
  local used = {} -- casts a window already used (one cast vouches for one window)
  for i, w in ipairs(ws) do
    local f = all[i]
    windowDetails(out, w)
    local problems = score(w, f, spells, used)
    if #problems == 0 then
      tally.ok = tally.ok + 1
      if f.notFishing then
        out[#out + 1] = "  score: ok (not fishing loot)"
      else
        out[#out + 1] = ("  score: ok (listed %s; received %s; confirmed %s)%s"):format(counts(f.listed), counts(f.own),
          counts(f.confirmed), next(f.ambiguous) and ("; ambiguous receipts " .. counts(f.ambiguous)) or "")
      end
    else
      local missed = false
      for _, p in ipairs(problems) do if p:find("^MISSED") then missed = true end end
      if missed then tally.missed = tally.missed + 1 else tally.other = tally.other + 1 end
      out[#out + 1] = "  score: " .. table.concat(problems, "; ")
    end
  end
  out[#out + 1] = ("pipeline: %d ok, %d missed, %d other problems"):format(tally.ok, tally.missed, tally.other)
  return ws, all
end

-- The open questions, tallied over every window.
local function questions(out, ws, all, spells)
  local zero, noClose, late, closedZero, closedMore, falseFirst, sources, tags, sent = {}, {}, {}, 0, 0, {}, {}, {}, {}
  for i, w in ipairs(ws) do
    local f = all[i]
    if f.zeroBeforeRepeat then zero[#zero + 1] = s(w.id) end
    if num(w.closes) == 0 then noClose[#noClose + 1] = ("%s (%s)"):format(s(w.id), s(w.ended or "open")) end
    local nextW = ws[i + 1]
    if nextW and num(nextW.t0) and session(nextW) == session(w) then
      for _, r in ipairs(list(w.receipts)) do
        local mine = f.ownKeys and f.ownKeys[receiptKey(w, r.itemID, r.t)]
        if mine and num(r.t) and r.t > nextW.t0 then late[#late + 1] = ("%s %s at %s"):format(s(w.id), s(r.itemID), off(r.t, nextW.t0)) end
      end
    end
    for _, n in ipairs(f.closesRead) do
      if n == 0 then closedZero = closedZero + 1 else closedMore = closedMore + 1 end
    end
    if f.fishing then
      if f.firstReadyFishing == false then falseFirst[#falseFirst + 1] = s(w.id) end
      local seen = {}
      for _, e in ipairs(list(w.ev)) do
        for _, sl in ipairs(list(e.slots)) do
          local key = s(sl.srcKind) .. ":" .. s(sl.srcId)
          if not seen[key] then
            seen[key] = true
            sources[key] = (sources[key] or 0) + 1
          end
          if sl.srcTag then
            local t = tags[sl.srcTag] or {}
            if t[#t] ~= s(w.id) then t[#t + 1] = s(w.id) end
            tags[sl.srcTag] = t
          end
        end
      end
      local c = w.cast
      if type(c) == "table" then
        local key = s(c.spell) .. " " .. s(c.name)
        sent[key] = (sent[key] or 0) + 1
      end
    end
  end
  local function joined(t) return #t > 0 and (#t .. ": " .. table.concat(t, ", ")) or "0" end
  out[#out + 1] = "open questions:"
  out[#out + 1] = ("  READY listing zero slots before a repeat: %d window(s)%s"):format(#zero, #zero > 0 and (": " .. table.concat(zero, " ")) or "")
  out[#out + 1] = "  windows that never saw LOOT_CLOSED: " .. joined(noClose)
  out[#out + 1] = "  receipts after the next window's READY: " .. joined(late)
  out[#out + 1] = ("  GetNumLootItems() at LOOT_CLOSED: %d read 0, %d read more"):format(closedZero, closedMore)
  out[#out + 1] = "  IsFishingLoot() false at the first READY of a fishing window: " .. joined(falseFirst)
  local src = {}
  for k, v in pairs(sources) do src[#src + 1] = k .. " x" .. v end
  table.sort(src)
  out[#out + 1] = "  fishing loot sources: " .. (#src > 0 and table.concat(src, ", ") or "none")
  local rep = {}
  for tag, ids in pairs(tags) do
    if #ids > 1 then rep[#rep + 1] = ("#%s in %s"):format(tag, table.concat(ids, " ")) end
  end
  table.sort(rep)
  out[#out + 1] = "  source tags seen in more than one window: " .. (#rep > 0 and table.concat(rep, "; ") or "none")
  local casts = {}
  for k, v in pairs(sent) do
    local id = tonumber(k:match("^(%d+)"))
    casts[#casts + 1] = k .. " x" .. v .. ((id and not spells[id]) and " (not in Data/FishingSpells.lua)" or "")
  end
  table.sort(casts)
  out[#out + 1] = "  SENT before fishing windows: " .. (#casts > 0 and table.concat(casts, ", ") or "none")
end

-- Catch records and the ring ------------------------------------------------------------------

local function catches(out, cap, indices, damaged)
  if damaged then
    out[#out + 1] = "  (damaged catch list)"
  end
  for _, i in ipairs(indices) do
    local c = cap.catches[i]
    if type(c) ~= "table" then
      out[#out + 1] = ("%3d (damaged catch)"):format(i)
    else
      out[#out + 1] = ("%3d %-28s id=%-6s q=%s x%s cls=%s/%s %s/%s map=%s src=%s:%s spell=%s(%s) skill=%s lure=%s hour=%s:%s"):format(
        i, s(c.name), s(c.itemID), s(c.quality), s(c.qty),
        s(type(c.item) == "table" and c.item.classID), s(type(c.item) == "table" and c.item.subClassID),
        s(c.zone), s(c.sub), s(c.map), s(c.srcKind), s(c.srcId),
        s(c.channelName), s(c.channelSpell), s(type(c.skill) == "table" and c.skill.rank),
        s(type(c.lure) == "table" and c.lure.enchantID), s(c.hour), s(c.minute))
      if c.itemInfoPending then out[#out + 1] = "    (item info still pending)" end
    end
  end
end

-- AFK records (capture.afk, account schema 4: AzerothAquarium/Adapters/Away.lua) ------------------------------------

-- A value on one line; a table as {k=v,...} with its keys sorted, one level deep.
local function flat(v, depth)
  if type(v) ~= "table" then return s(v) end
  if (depth or 0) >= 1 then return "{...}" end
  local parts = {}
  for k, x in pairs(v) do parts[#parts + 1] = s(k) .. "=" .. flat(x, 1) end
  table.sort(parts)
  return "{" .. table.concat(parts, ",") .. "}"
end

-- Every record, oldest first, each kind printed alike: its GetTime, its kind, then its other fields sorted by name.
-- P33 reads the flag and away records, P34 the camping and logout ones, P35 the Watch view's.
local function afk(out, cap)
  local indices, damaged = recordIndices(cap.afk)
  if damaged then out[#out + 1] = "  (damaged AFK list)" end
  local recs = {}
  for _, i in ipairs(indices) do recs[#recs + 1] = cap.afk[i] end
  if #recs == 0 then
    out[#out + 1] = "AFK (P33-P35): none recorded"
    return
  end
  local kinds = {}
  for _, r in ipairs(recs) do
    local k = type(r) == "table" and s(r.e) or "?"
    kinds[k] = (kinds[k] or 0) + 1
  end
  local tally = {}
  for k, n in pairs(kinds) do tally[#tally + 1] = k .. " x" .. n end
  table.sort(tally)
  out[#out + 1] = ("AFK (P33-P35): %d records: %s"):format(#recs, table.concat(tally, ", "))
  for _, r in ipairs(recs) do
    if type(r) ~= "table" then
      out[#out + 1] = "  ? " .. s(r)
    else
      local fields = {}
      for k, v in pairs(r) do
        if k ~= "e" and k ~= "t" then fields[#fields + 1] = s(k) .. "=" .. flat(v) end
      end
      table.sort(fields)
      local t = num(r.t) and ("%.3f"):format(r.t) or s(r.t)
      out[#out + 1] = ("  %s %s %s"):format(t, s(r.e), table.concat(fields, " "))
    end
  end
end

function Report.lines(db)
  db = type(db) == "table" and db or {}
  local cap = type(db.capture) == "table" and db.capture or {}
  local meta = type(cap.meta) == "table" and cap.meta or {}
  local out = {}
  local indices, damaged = {}, {}
  for _, name in ipairs({ "events", "catches", "windows", "errors" }) do
    indices[name], damaged[name] = recordIndices(cap[name])
  end
  -- Account schema 1 predates loot windows. From schema 2 the list exists even if empty.
  if cap.windows == nil and (tonumber(db.schema) or 0) >= 2 then damaged.windows = true end
  header(out, db, cap, meta, indices)
  modules(out, meta)
  errors(out, cap, indices.errors, damaged.errors)
  selftest(out, meta)
  bench(out, meta)
  local spells = fishingSpells()
  local ws, all = windows(out, cap, spells, indices.windows, damaged.windows)
  if ws then questions(out, ws, all, spells) end
  catches(out, cap, indices.catches, damaged.catches)
  if damaged.events then out[#out + 1] = "  (damaged event list)" end
  local seq = {}
  for i = math.max(1, #indices.events - 40), #indices.events do
    seq[#seq + 1] = generalEventName(cap.events[indices.events[i]])
  end
  out[#out + 1] = "last events: " .. table.concat(seq, " > ")
  afk(out, cap)
  return out
end

-- Run as a script: print the report for the file named on the command line.
local isMain = type(arg) == "table" and type(arg[0]) == "string" and arg[0]:find("capture%-report%.lua$") ~= nil
if isMain then
  local path = ...
  if type(path) ~= "string" then
    io.stderr:write("usage: lua tools/capture-report.lua <SavedVariables file>\n")
    os.exit(2)
  end
  for _, line in ipairs(Report.lines(Report.load(path))) do print(line) end
end

return Report
