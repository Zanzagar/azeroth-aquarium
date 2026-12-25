-- Pure transport layer for addon messages: a compact deterministic codec.
-- Implements docs/design/owner-forks.md#decided-social-2026-12-01. No WoW API calls (Core is pure).
local _, ns = ...

local Wire = {}
ns.Wire = Wire

local byte, char, find, format, gsub, sub = string.byte, string.char, string.find, string.format, string.gsub, string.sub
local concat = table.concat
local floor, fmod, frexp, ldexp, huge = math.floor, math.fmod, math.frexp, math.ldexp, math.huge

local MAX_INT = 2 ^ 53 -- integers up to this magnitude are exact in a Lua 5.1 number
Wire.MAX_DEPTH = 8     -- nested tables, in both directions
local DIGITS = "0123456789abcdefghijklmnopqrstuvwxyz"

-- Codec ---------------------------------------------------------------------------------------
-- Tokens:  T true · F false · I<int> · N<m>.<e> · S<text>; · [values] · {key value ...}
-- A table whose keys are exactly 1..n (including the empty table) is a list; any other table is a
-- record whose keys (integers or strings only) are sorted by their encoded bytes.
-- Integers are base 36. Other finite numbers are exact: m * 2^e with m odd (frexp/ldexp, so no
-- printf rounding and the same bytes on every platform).
-- Output bytes are printable ASCII 0x21-0x7E except '|': chat refuses NUL and '|', and with no
-- whitespace a server can't trim anything. String bytes outside that set, plus the string
-- terminator ';' and the escape '~' itself, travel as '~' and two upper-case hex digits.
local NEEDS_ESCAPE = "[%z\1-\32;|~\127-\255]"

local function escapeByte(c) return format("~%02X", byte(c)) end

local function int36(n) -- n: integer with |n| <= MAX_INT
  local neg = n < 0
  if neg then n = -n end
  if n == 0 then return "0" end
  local out = {}
  while n > 0 do
    local d = fmod(n, 36)
    out[#out + 1] = sub(DIGITS, d + 1, d + 1)
    n = (n - d) / 36
  end
  local s = {}
  for i = #out, 1, -1 do s[#s + 1] = out[i] end
  return (neg and "-" or "") .. concat(s)
end

-- m * 2^e with m odd, for a finite number that is not an exact integer up to MAX_INT.
local function floatToken(x)
  local f, e = frexp(x)
  local m = f * 2 ^ 53
  e = e - 53
  while fmod(m, 2) == 0 do m = m / 2; e = e + 1 end
  return "N" .. int36(m) .. "." .. int36(e)
end

local function isInt(v) return v == floor(v) and v >= -MAX_INT and v <= MAX_INT end

-- Byte-wise comparison: Lua's '<' on strings follows the C locale's collation (strcoll).
local function bytesLess(a, b)
  local la, lb = #a, #b
  for i = 1, (la < lb and la or lb) do
    local x, y = byte(a, i), byte(b, i)
    if x ~= y then return x < y end
  end
  return la < lb
end

local encodeValue

local function encodeTable(t, out, depth)
  if depth > Wire.MAX_DEPTH then return false, "depth" end
  local n = 0
  for _ in pairs(t) do n = n + 1 end
  local isList = true
  for i = 1, n do
    if t[i] == nil then isList = false; break end
  end
  if isList then
    out[#out + 1] = "["
    for i = 1, n do
      local ok, err = encodeValue(t[i], out, depth)
      if not ok then return false, err end
    end
    out[#out + 1] = "]"
    return true
  end
  local keys, tokens = {}, {}
  for k in pairs(t) do
    local kt = type(k)
    if not ((kt == "number" and isInt(k)) or kt == "string") then return false, "key" end
    local kout = {}
    encodeValue(k, kout, depth)
    tokens[k] = concat(kout)
    keys[#keys + 1] = k
  end
  table.sort(keys, function(a, b) return bytesLess(tokens[a], tokens[b]) end)
  out[#out + 1] = "{"
  for i = 1, #keys do
    out[#out + 1] = tokens[keys[i]]
    local ok, err = encodeValue(t[keys[i]], out, depth)
    if not ok then return false, err end
  end
  out[#out + 1] = "}"
  return true
end

function encodeValue(v, out, depth)
  local tv = type(v)
  if tv == "boolean" then
    out[#out + 1] = v and "T" or "F"
  elseif tv == "number" then
    if v ~= v or v == huge or v == -huge then return false, "number" end
    out[#out + 1] = isInt(v) and ("I" .. int36(v)) or floatToken(v)
  elseif tv == "string" then
    out[#out + 1] = "S" .. gsub(v, NEEDS_ESCAPE, escapeByte) .. ";"
  elseif tv == "table" then
    return encodeTable(v, out, depth + 1)
  else
    return false, "type:" .. tv
  end
  return true
end

-- Encode(value) -> string, or nil plus a reason when the value can't be encoded.
function Wire.Encode(v)
  local out = {}
  local ok, err = encodeValue(v, out, 0)
  if not ok then return nil, err end
  return concat(out)
end

-- Decoding: strict and canonical, so a string that decodes re-encodes to itself. Never errors.
local function parseInt36(s, pos)
  local start, neg = pos, false
  if sub(s, pos, pos) == "-" then neg = true; pos = pos + 1 end
  local _, e = find(s, "^[0-9a-z]+", pos)
  if not e or e - pos + 1 > 11 then return nil end
  local n = 0
  for i = pos, e do
    local c = byte(s, i)
    n = n * 36 + (c <= 57 and c - 48 or c - 87)
  end
  if n > MAX_INT then return nil end
  if neg then n = -n end
  -- Canonical spelling only: no leading zeros, no "-0", and nothing that rounded on the way in
  -- (11 digits can exceed 2^53).
  if int36(n) ~= sub(s, start, e) then return nil end
  return n, e + 1
end

local function unescapeString(body)
  if find(body, "[^\33-\58\60-\123\125\126]") then return nil end -- raw bytes outside the alphabet
  local ok = true
  local out = gsub(body, "~(.?.?)", function(hex)
    if not ok then return "" end
    if not find(hex, "^[0-9A-F][0-9A-F]$") then ok = false; return "" end
    local c = char(tonumber(hex, 16))
    if not find(c, NEEDS_ESCAPE) then ok = false; return "" end -- an escape that was not needed
    return c
  end)
  if not ok then return nil end
  return out
end

local decodeValue

local function decodeList(s, pos, depth)
  local t, n = {}, 0
  while sub(s, pos, pos) ~= "]" do
    local v, p = decodeValue(s, pos, depth)
    if p == nil then return nil end
    n = n + 1
    t[n] = v
    pos = p
  end
  return t, pos + 1
end

local function decodeRecord(s, pos, depth)
  local t, n, prev = {}, 0, nil
  while sub(s, pos, pos) ~= "}" do
    local tag = sub(s, pos, pos)
    if tag ~= "I" and tag ~= "S" then return nil end
    local k, p = decodeValue(s, pos, depth)
    if p == nil then return nil end
    local token = sub(s, pos, p - 1)
    if prev and not bytesLess(prev, token) then return nil end -- keys must be sorted and unique
    prev = token
    local v, q = decodeValue(s, p, depth)
    if q == nil then return nil end
    t[k] = v
    n = n + 1
    pos = q
  end
  local isList = true -- keys exactly 1..n (or none) must have been written as a list
  for i = 1, n do
    if t[i] == nil then isList = false; break end
  end
  if isList then return nil end
  return t, pos + 1
end

function decodeValue(s, pos, depth)
  local tag = sub(s, pos, pos)
  if tag == "T" then return true, pos + 1 end
  if tag == "F" then return false, pos + 1 end
  if tag == "I" then return parseInt36(s, pos + 1) end
  if tag == "N" then
    local m, p = parseInt36(s, pos + 1)
    if not m or sub(s, p, p) ~= "." then return nil end
    local e, after = parseInt36(s, p + 1)
    if not e or e < -2000 or e > 2000 then return nil end
    local x = ldexp(m, e)
    if x ~= x or x == huge or x == -huge or isInt(x) then return nil end
    if floatToken(x) ~= sub(s, pos, after - 1) then return nil end -- not the canonical form
    return x, after
  end
  if tag == "S" then
    local e = find(s, ";", pos + 1, true)
    if not e then return nil end
    local str = unescapeString(sub(s, pos + 1, e - 1))
    if str == nil then return nil end
    return str, e + 1
  end
  if tag == "[" or tag == "{" then
    if depth >= Wire.MAX_DEPTH then return nil end
    if tag == "[" then return decodeList(s, pos + 1, depth + 1) end
    return decodeRecord(s, pos + 1, depth + 1)
  end
  return nil
end

-- Decode(string) -> value, or nil plus a reason. Garbage never raises an error.
function Wire.Decode(s)
  if type(s) ~= "string" then return nil, "decode" end
  local v, nextPos = decodeValue(s, 1, 0)
  if nextPos == nil or nextPos ~= #s + 1 then return nil, "decode" end
  return v
end

-- Schemas -------------------------------------------------------------------------------------
-- Every message type declares its fields; anything else is refused, in both directions. Field
-- specs: string {maxLen, minLen?, pattern?} · int {min, max} · number {min, max} · boolean ·
-- list {items, maxItems, minItems?} · record {fields}; any field may say required = true.
-- Validate returns true, or false plus "<problem>:<field path>" (unknown, missing, type, range,
-- length, pattern, items) or "type" (unknown message type) or "payload" (not a table).

Wire.PROTOCOL = 1     -- version of the message types below; peers exchange it in 'hello'
Wire.MIN_PROTOCOL = 1 -- the oldest protocol this build still understands

local FIELD_TYPES = { string = true, int = true, number = true, boolean = true, list = true, record = true }

local compileField

local function compileFields(fields, where)
  assert(type(fields) == "table", where .. ": fields must be a table")
  local out, names = {}, {}
  for name, spec in pairs(fields) do
    assert(type(name) == "string" and name ~= "", where .. ": field names are strings")
    out[name] = compileField(spec, where .. "." .. name)
    names[#names + 1] = name
  end
  table.sort(names)
  return { kind = "record", fields = out, names = names }
end

function compileField(spec, where)
  assert(type(spec) == "table" and FIELD_TYPES[spec.type], where .. ": unknown field type")
  local kind = spec.type
  local f
  if kind == "string" then
    assert(type(spec.maxLen) == "number", where .. ": a string needs maxLen")
    f = { kind = kind, maxLen = spec.maxLen, minLen = spec.minLen or 0, pattern = spec.pattern }
  elseif kind == "int" or kind == "number" then
    assert(type(spec.min) == "number" and type(spec.max) == "number", where .. ": a number needs min and max")
    f = { kind = kind, min = spec.min, max = spec.max }
  elseif kind == "boolean" then
    f = { kind = kind }
  elseif kind == "list" then
    assert(type(spec.maxItems) == "number" and spec.items, where .. ": a list needs items and maxItems")
    f = { kind = kind, items = compileField(spec.items, where .. "[]"), maxItems = spec.maxItems,
      minItems = spec.minItems or 0 }
  else
    f = compileFields(spec.fields, where)
  end
  f.required = spec.required == true
  return f
end

local function keyName(k)
  local tk = type(k)
  if tk == "string" then return sub(k, 1, 32) end
  if tk == "number" then return tostring(k) end
  return "?"
end

local function join(path, name) return path == "" and name or (path .. "." .. name) end

local checkField

local function checkRecord(f, v, path)
  if type(v) ~= "table" then return false, "type:" .. path end
  for k in pairs(v) do
    if type(k) ~= "string" or f.fields[k] == nil then return false, "unknown:" .. join(path, keyName(k)) end
  end
  for i = 1, #f.names do
    local name = f.names[i]
    local spec, value = f.fields[name], v[name]
    if value == nil then
      if spec.required then return false, "missing:" .. join(path, name) end
    else
      local ok, why = checkField(spec, value, join(path, name))
      if not ok then return false, why end
    end
  end
  return true
end

function checkField(f, v, path)
  local kind, tv = f.kind, type(v)
  if kind == "string" then
    if tv ~= "string" then return false, "type:" .. path end
    if #v > f.maxLen or #v < f.minLen then return false, "length:" .. path end
    if f.pattern and not find(v, f.pattern) then return false, "pattern:" .. path end
  elseif kind == "int" then
    if tv ~= "number" or v ~= floor(v) then return false, "type:" .. path end
    if v < f.min or v > f.max then return false, "range:" .. path end
  elseif kind == "number" then
    if tv ~= "number" then return false, "type:" .. path end
    if not (v >= f.min and v <= f.max) then return false, "range:" .. path end
  elseif kind == "boolean" then
    if tv ~= "boolean" then return false, "type:" .. path end
  elseif kind == "list" then
    if tv ~= "table" then return false, "type:" .. path end
    local n = 0
    for _ in pairs(v) do n = n + 1 end
    for i = 1, n do
      if v[i] == nil then return false, "type:" .. path end
    end
    if n > f.maxItems or n < f.minItems then return false, "items:" .. path end
    for i = 1, n do
      local ok, why = checkField(f.items, v[i], path .. "." .. i)
      if not ok then return false, why end
    end
  else
    return checkRecord(f, v, path)
  end
  return true
end

local Registry = {}
Registry.__index = Registry

-- newRegistry(schemas?): a set of message types; schemas maps name -> spec (e.g. Wire.SCHEMAS).
function Wire.newRegistry(schemas)
  local r = setmetatable({ types = {} }, Registry)
  if schemas then
    local names = {}
    for name in pairs(schemas) do names[#names + 1] = name end
    table.sort(names)
    for _, name in ipairs(names) do r:Register(name, schemas[name]) end
  end
  return r
end

-- Register(name, spec): spec = { priority = "control"|"data", fields = {...}, check = fn? }.
-- A malformed spec is a programming error, so it raises.
function Registry:Register(name, spec)
  assert(type(name) == "string" and #name <= 16 and find(name, "^[a-z][a-z0-9%-]*$"),
    "bad message type name: " .. tostring(name))
  assert(self.types[name] == nil, "message type registered twice: " .. name)
  assert(type(spec) == "table" and (spec.priority == "control" or spec.priority == "data"),
    name .. ": priority must be control or data")
  assert(spec.check == nil or type(spec.check) == "function", name .. ": check must be a function")
  self.types[name] = { name = name, priority = spec.priority, record = compileFields(spec.fields, name),
    check = spec.check }
  return self.types[name]
end

function Registry:Get(name) return self.types[name] end

function Registry:Validate(name, payload)
  local t = self.types[name]
  if not t then return false, "type" end
  if type(payload) ~= "table" then return false, "payload" end
  local ok, why = checkRecord(t.record, payload, "")
  if ok and t.check then ok, why = t.check(payload) end
  return ok == true, why
end

-- The guild messages of R3 (docs/design/gdd.md:586-593, K67). Core/Messages.lua writes and reads them and says what the
-- one-letter fields are. Rows travel as columns, one list a field, so that each field has its own range and no name is
-- sent twice. A range is what the field can hold: what a value may be is for Messages and the Sim modules to judge.
local BYTE, WORD, LONG, WHOLE = 255, 65535, 4294967295, MAX_INT - 1

local function int(min, max, optional) return { type = "int", min = min, max = max, required = not optional } end

local function column(min, max, minItems, maxItems)
  return { type = "list", items = int(min, max), minItems = minItems, maxItems = maxItems, required = true }
end

-- A row has every field, so the columns are of one length.
local function even(names)
  return function(p)
    for i = 2, #names do
      if #p[names[i]] ~= #p[names[1]] then return false, "items:" .. names[i] end
    end
    return true
  end
end

-- The message types this build speaks (protocol Wire.PROTOCOL).
Wire.SCHEMAS = {
  -- Version handshake. Frozen: a later protocol adds new types rather than changing this one, so
  -- every build can read every other build's hello. ask = true asks the receiver to answer with
  -- its own hello.
  hello = {
    priority = "control",
    fields = {
      proto = { type = "int", min = 1, max = 65535, required = true },
      min = { type = "int", min = 1, max = 65535, required = true },
      addon = { type = "string", minLen = 1, maxLen = 24, pattern = "^[%w%.%-%+]+$", required = true },
      ask = { type = "boolean" },
    },
    check = function(p)
      if p.min > p.proto then return false, "range:min" end
      return true
    end,
  },
  -- Placeholder: a tank shared with a guild or party member. The design defines its fields later
  -- (docs/design/owner-forks.md#decided-social-2026-12-01); until then it carries none.
  ["tank-card"] = { priority = "data", fields = {} },
  profile = { priority = "data", fields = {
    l = int(1, BYTE), t = column(0, BYTE, 5, 5), c = int(0, WORD), o = int(0, 15),
    f = int(0, WORD, true), w = int(0, BYTE, true), k = int(0, BYTE, true),
  } },
  board = { priority = "data", fields = {
    n = int(0, LONG), s = int(0, LONG), f = int(0, LONG), t = int(0, LONG), c = int(0, LONG),
    i = column(1, LONG, 0, 5), w = column(0, LONG, 0, 5), g = column(0, 7, 0, 5),
  }, check = even({ "i", "w", "g" }) },
  ["derby-open"] = { priority = "control", fields = {
    s = int(0, WHOLE), t = int(0, WHOLE), m = int(1, BYTE), d = int(0, LONG),
  } },
  ["derby-entry"] = { priority = "data", fields = {
    n = column(1, WORD, 1, 5), i = column(1, LONG, 1, 5), t = column(0, WHOLE, 1, 5), w = column(1, LONG, 1, 5),
  }, check = even({ "i", "n", "t", "w" }) },
  ["derby-end"] = { priority = "control", fields = { h = int(0, LONG) } },
  feed = { priority = "data", fields = {
    i = int(1, LONG), w = int(1, LONG), g = int(1, 7), q = int(3, 5),
  } },
}

-- Framing -------------------------------------------------------------------------------------
-- Every part is one addon message: "<v>:<type>:<id>:<part>:<total>:<chunk>", numbers in base 36.
-- The chunks, joined in part order, are the encoded payload. Limits come from the client:
-- 255 bytes a message (docs/research/forever-api.md:283).

Wire.VERSION = 1        -- the envelope and codec format; a receiver drops any other version
Wire.MAX_MESSAGE = 255  -- bytes in one addon message
Wire.MAX_PARTS = 16     -- parts in one message (one base-36 digit each, so at most 35)
Wire.MAX_BYTES = 4096   -- encoded payload bytes in one message
Wire.ID_SPACE = 36 ^ 4  -- message ids are 0 .. ID_SPACE-1 (four base-36 digits)
assert(Wire.MAX_PARTS <= 35)

-- Pack(registry, type, payload, id) -> list of message strings, or nil plus a reason: the
-- schema's reason, "type", "id" or "too-large".
function Wire.Pack(registry, msgType, payload, id)
  local ok, why = registry:Validate(msgType, payload)
  if not ok then return nil, why end
  if type(id) ~= "number" or id ~= floor(id) or id < 0 or id >= Wire.ID_SPACE then return nil, "id" end
  local body, err = Wire.Encode(payload)
  if not body then return nil, err end
  if #body > Wire.MAX_BYTES then return nil, "too-large" end
  local head = Wire.VERSION .. ":" .. msgType .. ":" .. int36(id) .. ":"
  local room = Wire.MAX_MESSAGE - #head - 4 -- part, ':', total, ':'
  local total = math.ceil(#body / room)
  if total > Wire.MAX_PARTS then return nil, "too-large" end
  local parts = {}
  for i = 1, total do
    parts[i] = head .. int36(i) .. ":" .. int36(total) .. ":" .. sub(body, (i - 1) * room + 1, i * room)
  end
  return parts
end

-- Reassembly ----------------------------------------------------------------------------------
-- Receive(sender, text, now) -> message {type, payload, id}, or nil plus a reason:
--   "pending" (a part was kept; more to come)  "dup" (already have it)
--   "sender" "header" "version" "type" "bounds"  (the line itself is wrong)
--   "limit-sender" "limit-total" "limit-bytes"   (a cap would be exceeded; memory stays bounded)
--   "decode" "schema"                             (the joined payload is invalid)
-- Reasons are a fixed set, so counting them can't grow memory. Nothing here ever executes data.

local Receiver = {}
Receiver.__index = Receiver

local RECEIVER_DEFAULTS = {
  timeout = 30,            -- seconds a reassembly may wait for its next new part
  maxParts = Wire.MAX_PARTS,
  maxBytes = Wire.MAX_BYTES, -- joined bytes of one message
  maxPerSender = 4,        -- reassemblies open at once for one sender
  maxPending = 64,         -- reassemblies open at once in total
  maxPendingBytes = 65536, -- buffered bytes in total
  recentTTL = 60,          -- seconds a finished message id is remembered (duplicates, other routes)
  maxRecent = 64,          -- finished ids remembered per sender; that sender's own oldest goes first
  maxRecentSenders = 128,  -- senders whose ids are remembered; the one heard from longest ago goes first
  maxSender = 64,          -- bytes in a sender name
}

function Wire.newReceiver(registry, opts)
  local o = {}
  for k, v in pairs(RECEIVER_DEFAULTS) do o[k] = (opts and opts[k]) or v end
  return setmetatable({ registry = registry, opts = o, pending = {}, pendingCount = 0, pendingBytes = 0,
    recent = {}, recentBy = {}, recentSenders = 0, nextPrune = 0 }, Receiver)
end

local function headerNumber(s, maxLen)
  if #s > maxLen then return nil end
  local n, after = parseInt36(s, 1)
  if after ~= #s + 1 then return nil end
  return n
end

function Receiver:drop(sender, id)
  local bySender = self.pending[sender]
  local entry = bySender and bySender.msgs[id]
  if not entry then return end
  bySender.msgs[id] = nil
  bySender.count = bySender.count - 1
  if bySender.count == 0 then self.pending[sender] = nil end
  self.pendingCount = self.pendingCount - 1
  self.pendingBytes = self.pendingBytes - entry.bytes
end

function Receiver:Prune(now)
  for sender, bySender in pairs(self.pending) do
    for id, entry in pairs(bySender.msgs) do
      if now - entry.last > self.opts.timeout then self:drop(sender, id) end
    end
  end
  for sender, q in pairs(self.recentBy) do
    while q.head <= q.tail and q[q.head].expires <= now do self:forgetOldest(q) end
    if q.head > q.tail then self:forgetSender(sender) end
  end
end

-- Finished ids sit in their sender's own queue, so one sender's lines (even ones that never decode)
-- can push out only that sender's ids, never another's (verifier wire-1). Each queue keeps explicit
-- head and tail indexes: '#' is unreliable once the front is nil.
function Receiver:forgetOldest(q)
  local item = q[q.head]
  if self.recent[item.key] == item.expires then self.recent[item.key] = nil end
  q[q.head] = nil
  q.head = q.head + 1
end

function Receiver:forgetSender(sender)
  local q = self.recentBy[sender]
  while q.head <= q.tail do self:forgetOldest(q) end
  self.recentBy[sender] = nil
  self.recentSenders = self.recentSenders - 1
end

-- At most maxRecentSenders senders keep a queue: a new one makes room by forgetting the sender
-- heard from longest ago (q.seen is refreshed by every line of theirs that Receive reads).
function Receiver:remember(sender, key, now)
  local o = self.opts
  local q = self.recentBy[sender]
  if not q then
    if self.recentSenders >= o.maxRecentSenders then
      local oldest, when
      for s, sq in pairs(self.recentBy) do
        if not when or sq.seen < when then oldest, when = s, sq.seen end
      end
      if oldest then self:forgetSender(oldest) end
    end
    q = { head = 1, tail = 0 }
    self.recentBy[sender] = q
    self.recentSenders = self.recentSenders + 1
  end
  q.seen = now
  local expires = now + o.recentTTL
  self.recent[key] = expires
  q.tail = q.tail + 1
  q[q.tail] = { key = key, expires = expires }
  if q.tail - q.head + 1 > o.maxRecent then self:forgetOldest(q) end
end

function Receiver:finish(sender, msgType, id, body, now)
  self:remember(sender, sender .. ":" .. id, now)
  local payload = Wire.Decode(body)
  if type(payload) ~= "table" then return nil, "decode" end
  if not self.registry:Validate(msgType, payload) then return nil, "schema" end
  return { type = msgType, payload = payload, id = id }
end

function Receiver:Receive(sender, text, now)
  local o = self.opts
  if type(sender) ~= "string" or sender == "" or #sender > o.maxSender then return nil, "sender" end
  if type(text) ~= "string" or #text > Wire.MAX_MESSAGE then return nil, "header" end
  local v, msgType, id36, part36, total36, chunk =
    string.match(text, "^([0-9a-z]+):([a-z][a-z0-9%-]*):([0-9a-z]+):([0-9a-z]+):([0-9a-z]+):(.*)$")
  if not v then return nil, "header" end
  local version, id = headerNumber(v, 2), headerNumber(id36, 4)
  local part, total = headerNumber(part36, 2), headerNumber(total36, 2)
  if not (version and id and part and total) or #msgType > 16 then return nil, "header" end
  if version ~= Wire.VERSION then return nil, "version" end
  if not self.registry:Get(msgType) then return nil, "type" end
  if total < 1 or total > o.maxParts or part < 1 or part > total or chunk == "" then return nil, "bounds" end
  if now >= self.nextPrune then
    self:Prune(now)
    self.nextPrune = now + 1
  end
  local heard = self.recentBy[sender]
  if heard then heard.seen = now end -- this sender was heard now
  local key = sender .. ":" .. id
  local seen = self.recent[key]
  if seen and seen > now then return nil, "dup" end
  if total == 1 then
    if #chunk > o.maxBytes then return nil, "limit-bytes" end
    return self:finish(sender, msgType, id, chunk, now)
  end

  local bySender = self.pending[sender]
  local entry = bySender and bySender.msgs[id]
  if entry and (now - entry.last > o.timeout or entry.type ~= msgType or entry.total ~= total
      or (entry.parts[part] and entry.parts[part] ~= chunk)) then
    self:drop(sender, id) -- stale, or contradicted by this part (an id reused after a reload)
    bySender, entry = self.pending[sender], nil
  end
  if entry and entry.parts[part] then
    entry.last = now -- a sender replaying from part 1 is still at work (Comm.RESEND_AFTER)
    return nil, "dup"
  end
  if not entry then
    if bySender and bySender.count >= o.maxPerSender then return nil, "limit-sender" end
    if self.pendingCount >= o.maxPending then
      self:Prune(now)
      if self.pendingCount >= o.maxPending then return nil, "limit-total" end
      bySender = self.pending[sender] -- the sweep may have removed this sender's table
    end
    if not bySender then
      bySender = { count = 0, msgs = {} }
      self.pending[sender] = bySender
    end
    entry = { type = msgType, total = total, parts = {}, have = 0, bytes = 0, last = now }
    bySender.msgs[id] = entry
    bySender.count = bySender.count + 1
    self.pendingCount = self.pendingCount + 1
  end
  if entry.bytes + #chunk > o.maxBytes then
    self:drop(sender, id)
    return nil, "limit-bytes"
  end
  if self.pendingBytes + #chunk > o.maxPendingBytes then
    if entry.have == 0 then self:drop(sender, id) end
    return nil, "limit-total"
  end
  entry.parts[part] = chunk
  entry.have = entry.have + 1
  entry.bytes = entry.bytes + #chunk
  entry.last = now
  self.pendingBytes = self.pendingBytes + #chunk
  if entry.have < total then return nil, "pending" end
  local body = concat(entry.parts, "", 1, total)
  self:drop(sender, id)
  return self:finish(sender, msgType, id, body, now)
end

function Receiver:Stats()
  local recent = 0
  for _ in pairs(self.recent) do recent = recent + 1 end
  return { pending = self.pendingCount, pendingBytes = self.pendingBytes, recent = recent,
    recentSenders = self.recentSenders }
end

-- Token bucket --------------------------------------------------------------------------------
-- A pure rate model on an injected clock: `now` is passed in, never read. It starts full, holds at
-- most `capacity` tokens and refills at `rate` tokens a second. A clock that runs backwards mints
-- nothing (refill waits until time passes the latest moment seen).

local Bucket = {}
Bucket.__index = Bucket
local EPSILON = 1e-9 -- float dust: 0.9999999999 tokens counts as one

function Wire.newBucket(capacity, rate, now)
  assert(type(capacity) == "number" and capacity >= 1 and type(rate) == "number" and rate > 0, "bad bucket")
  return setmetatable({ capacity = capacity, rate = rate, tokens = capacity, last = now or 0 }, Bucket)
end

function Bucket:Tokens(now)
  if now > self.last then
    local t = self.tokens + (now - self.last) * self.rate
    self.tokens = t < self.capacity and t or self.capacity
    self.last = now
  end
  return self.tokens
end

-- Take(now) -> true and spends a token, or false when none is ready.
function Bucket:Take(now)
  if self:Tokens(now) + EPSILON < 1 then return false end
  self.tokens = self.tokens - 1
  if self.tokens < 0 then self.tokens = 0 end
  return true
end

-- Wait(now) -> seconds until Take can succeed (0 when it can now). From an earlier clock, refill
-- resumes only once time passes the latest moment seen.
function Bucket:Wait(now)
  local t = self:Tokens(now)
  if t + EPSILON >= 1 then return 0 end
  return (1 - t) / self.rate + (self.last > now and self.last - now or 0)
end

-- Drain(now): the server says we are over its limit, so start from empty.
function Bucket:Drain(now)
  self:Tokens(now)
  self.tokens = 0
end
