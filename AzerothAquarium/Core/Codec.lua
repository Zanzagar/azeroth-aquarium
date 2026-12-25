-- Pure codec for the AAQ 1 export line, the one line of our saved data that the desktop companion reads. The format is
-- docs/design/asap-plan.md Appendix B: "!AAQ:1!" .. Base64 of canonical JSON .. "!" .. the JSON's Adler-32. Canonical:
-- the same payload always gives the same bytes, so the tests here, the client's self-test and the companion's tests can
-- compare whole lines.
--   Codec.exportLine(payload) -> the line
--   Codec.json(v)             -> canonical JSON; raises on anything the format has no form for
--   Codec.base64(s), Codec.adler32hex(s)
-- And the way back, with plain-text tokens for the chat: the sharing that works when addon messages do not
-- (docs/design/owner-forks.md#decided-social-fallback-2026-12-01). What is read is text a stranger pasted, so nothing
-- below raises on it, and it proves nothing: received data never changes a collection (gdd.md:608).
--   Codec.importLine(text) -> payload, or nil and a reason. Test it with == nil: a payload may be false.
--       "empty"; "limit" (TUNE below); "frame" (no AAQ line, or a cut one); "version" (not AAQ 1); "base64" and
--       "damaged" (changed on the way); "json" (nothing Codec.json writes). A payload it gives is written as the same
--       line again.
--   Codec.unbase64(text)   -> the bytes, or nil and "base64" or "limit"
--   Codec.parse(json)      -> the value, or nil and "json" or "limit". Canonical JSON only.
--   Codec.token(kind, fields) -> text, or nil and what is wrong: "kind", or the name of a part with nothing in it.
--       "Feat" { name } gives "[Feat: Ten Legends]" (feats.md:493), and "Fish" { name, grade, weight } the same frame,
--       "[Fish: name, grade, weight]" [T]. The parts are text in the player's language: grade and weight as Locales
--       writes them. A part loses "|", square brackets and control bytes, and all past TUNE.partBytes.
--   Codec.findTokens(line) -> a list of { from, to, kind, fields }: line:sub(from, to) is the token. What Codec.token
--       would not write is no token.
local _, ns = ...

local Codec = {}
ns.Codec = Codec

local byte, format, gsub, sub = string.byte, string.format, string.gsub, string.sub
local concat, sort = table.concat, table.sort
local floor, min = math.floor, math.min

-- TUNABLE [T]: no document gives these. They bound the work that a pasted text can cause.
local TUNE = {
  maxText = 65536, -- bytes of text for one reader: a full tank's line is about 6,300 today
  maxDepth = 8, -- tables inside each other: a tank's export is 3 deep today
  maxValues = 20000, -- values in one payload, tables counted and keys not: a full tank has about 500 today
  partBytes = 48, -- a token's name, grade or weight: the longest token is 156 bytes
}

-- JSON ------------------------------------------------------------------------------------------

-- Byte order, byte by byte. Never Lua's own < on strings: it follows the C library's collation (strcoll), and en_US, for
-- one, puts "capacity" before "Zed".
local function byteLess(a, b)
  for i = 1, min(#a, #b) do
    local x, y = byte(a, i), byte(b, i)
    if x ~= y then return x < y end
  end
  return #a < #b
end

-- JSON's control characters are the bytes below 32 (RFC 8259 section 7). Every other byte, UTF-8 included, is copied raw.
local ESCAPES = { ['"'] = '\\"', ["\\"] = "\\\\", ["\b"] = "\\b", ["\f"] = "\\f", ["\n"] = "\\n", ["\r"] = "\\r",
  ["\t"] = "\\t" }
local function escape(c) return ESCAPES[c] or format("\\u%04x", byte(c)) end
local function quote(s) return '"' .. gsub(s, '[%z\1-\31"\\]', escape) .. '"' end

-- Whole numbers only, and only inside +-2^53, where a Lua number (and JavaScript's) holds every one of them exactly.
-- Written with %.0f, because the client's %d takes a 32-bit C long (Capture/SelfTest.lua).
local EXACT = 2 ^ 53
local function number(v)
  if v ~= floor(v) or v <= -EXACT or v >= EXACT then
    error("AAQ: cannot write the number " .. tostring(v) .. ", only whole numbers inside +-2^53")
  end
  return format("%.0f", v)
end

local function encode(v)
  local kind = type(v)
  if kind == "string" then return quote(v) end
  if kind == "number" then return number(v) end
  if kind == "boolean" then return v and "true" or "false" end
  if kind ~= "table" then error("AAQ: cannot write a " .. kind) end
  local keys, parts = {}, {}
  for k in pairs(v) do keys[#keys + 1] = k end
  local isArray = true -- its keys are exactly 1..n; an empty table counts
  for i = 1, #keys do
    if rawget(v, i) == nil then isArray = false; break end
  end
  if isArray then
    for i = 1, #keys do parts[i] = encode(v[i]) end
    return "[" .. concat(parts, ",") .. "]"
  end
  for _, k in ipairs(keys) do
    if type(k) ~= "string" then
      error("AAQ: cannot write a key that is a " .. type(k) .. ", only strings, or exactly 1..n")
    end
  end
  sort(keys, byteLess)
  for i, k in ipairs(keys) do parts[i] = quote(k) .. ":" .. encode(v[k]) end
  return "{" .. concat(parts, ",") .. "}"
end

Codec.json = encode

-- Base64 ----------------------------------------------------------------------------------------

local ALPHABET = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local DIGIT = {}
for i = 0, 63 do DIGIT[i] = sub(ALPHABET, i + 1, i + 1) end

-- Standard Base64 (RFC 4648 section 4), padded with "=".
function Codec.base64(s)
  local out = {}
  for i = 1, #s, 3 do
    local a, b, c = byte(s, i, i + 2)
    local group = a * 65536 + (b or 0) * 256 + (c or 0)
    out[#out + 1] = DIGIT[floor(group / 262144)] .. DIGIT[floor(group / 4096) % 64]
      .. (b and DIGIT[floor(group / 64) % 64] or "=") .. (c and DIGIT[group % 64] or "=")
  end
  return concat(out)
end

-- Adler-32 --------------------------------------------------------------------------------------

-- zlib's checksum (RFC 1950) as 8 lowercase hex digits. Written as two 16-bit halves, because the client's %x, like its
-- %d, takes a 32-bit C long (Capture/SelfTest.lua).
function Codec.adler32hex(s)
  local a, b = 1, 0
  for i = 1, #s do
    a = (a + byte(s, i)) % 65521
    b = (b + a) % 65521
  end
  return format("%04x%04x", b, a)
end

-- The line --------------------------------------------------------------------------------------

function Codec.exportLine(payload)
  local json = Codec.json(payload)
  return "!AAQ:1!" .. Codec.base64(json) .. "!" .. Codec.adler32hex(json)
end

-- Reading back ----------------------------------------------------------------------------------

local char, find, match = string.char, string.find, string.match

-- DIGIT, backwards: the value of a digit's byte.
local VALUE = {}
for i = 0, 63 do VALUE[byte(ALPHABET, i + 1)] = i end

function Codec.unbase64(text)
  if type(text) ~= "string" then return nil, "base64" end
  if #text > TUNE.maxText then return nil, "limit" end
  if #text % 4 ~= 0 or not find(text, "^[A-Za-z0-9+/]*=?=?$") then return nil, "base64" end
  local out = {}
  for i = 1, #text, 4 do
    local a, b, c, d = byte(text, i, i + 3)
    c, d = VALUE[c], VALUE[d] -- nil for the padding
    local group = VALUE[a] * 262144 + VALUE[b] * 4096 + (c or 0) * 64 + (d or 0)
    local x, y, z = floor(group / 65536), floor(group / 256) % 256, group % 256
    -- A short group has bits to spare. The writer leaves them 0, and any other value would be a second spelling.
    if (not c and y ~= 0) or (not d and z ~= 0) then return nil, "base64" end
    out[#out + 1] = d and char(x, y, z) or c and char(x, y) or char(x)
  end
  return concat(out)
end

-- escape, backwards: the writer's 34 escapes and no others, so a second spelling such as "\/" or "\u0041" is refused.
local UNESCAPE = {}
for c in ('"\\'):gmatch(".") do UNESCAPE[escape(c)] = c end
for b = 0, 31 do UNESCAPE[escape(char(b))] = char(b) end

-- Each of these reads one thing at byte `at` of s and gives it with the byte after it, or nil.

local function readString(s, at)
  local parts = {}
  at = at + 1
  while true do
    local stop = find(s, '[%z\1-\31"\\]', at)
    if not stop then return nil end
    parts[#parts + 1] = sub(s, at, stop - 1)
    if byte(s, stop) == 34 then return concat(parts), stop + 1 end
    local size = UNESCAPE[sub(s, stop, stop + 1)] and 2 or 6
    local c = UNESCAPE[sub(s, stop, stop + size - 1)]
    if not c then return nil end
    parts[#parts + 1] = c
    at = stop + size
  end
end

local function readNumber(s, at)
  local digits = match(s, "^-?%d+", at)
  if not digits or find(digits, "^-?0%d") then return nil end
  local v = tonumber(digits) -- "-0" too: the writer writes a negative zero so
  if v <= -EXACT or v >= EXACT then return nil end
  return v, at + #digits
end

function Codec.parse(json)
  if type(json) ~= "string" then return nil, "json" end
  if #json > TUNE.maxText then return nil, "limit" end
  local at, values = 1, 0

  -- The next byte, if it is c. at moves past it.
  local function skip(c)
    if sub(json, at, at) ~= c then return false end
    at = at + 1
    return true
  end

  -- Each gives what it read, or nil and the reason. at moves past it. depth: how many tables it sits in.
  local value

  local function array(depth)
    local v = {}
    if skip("]") then return v end
    repeat
      local item, why = value(depth)
      if item == nil then return nil, why end
      v[#v + 1] = item
    until not skip(",")
    if not skip("]") then return nil, "json" end
    return v
  end

  local function object(depth)
    local v, last = {}, nil
    repeat -- "{}" is refused here: the writer gives an empty table as "[]"
      if sub(json, at, at) ~= '"' then return nil, "json" end
      local key, after = readString(json, at)
      if not key or (last and not byteLess(last, key)) then return nil, "json" end
      at, last = after, key
      if not skip(":") then return nil, "json" end
      local item, why = value(depth)
      if item == nil then return nil, why end
      v[key] = item
    until not skip(",")
    if not skip("}") then return nil, "json" end
    return v
  end

  function value(depth)
    values = values + 1
    if values > TUNE.maxValues then return nil, "limit" end
    local isArray = skip("[")
    if isArray or skip("{") then
      if depth == TUNE.maxDepth then return nil, "limit" end
      return (isArray and array or object)(depth + 1)
    end
    local v, after
    if sub(json, at, at) == '"' then
      v, after = readString(json, at)
    elseif sub(json, at, at + 3) == "true" then
      v, after = true, at + 4
    elseif sub(json, at, at + 4) == "false" then
      v, after = false, at + 5
    else
      v, after = readNumber(json, at)
    end
    if v == nil then return nil, "json" end
    at = after
    return v
  end

  local v, why = value(0)
  if v == nil then return nil, why end
  if at <= #json then return nil, "json" end
  return v
end

-- Spaces and line ends, off both ends. The end is walked back byte by byte: a pattern such as "(.-)[ \r\n]*$" would
-- start again at every space of a long run inside the text.
local BLANK = { [10] = true, [13] = true, [32] = true }
local function trim(s)
  local first, last = find(s, "[^ \r\n]"), #s
  if not first then return "" end
  while BLANK[byte(s, last)] do last = last - 1 end
  return sub(s, first, last)
end

function Codec.importLine(text)
  if type(text) ~= "string" then return nil, "empty" end
  if #text > TUNE.maxText then return nil, "limit" end
  text = trim(text)
  if text == "" then return nil, "empty" end
  local version = match(text, "^!AAQ:(%d+)!")
  if not version then return nil, "frame" end
  if version ~= "1" then return nil, "version" end -- whatever follows: AAQ 2 may change the frame
  local body, sum = match(text, "^!AAQ:1!([^!]*)!([^!]*)$")
  if not body or #sum ~= 8 or find(sum, "[^0-9a-f]") then return nil, "frame" end
  local json, why = Codec.unbase64(body)
  if not json then return nil, why end
  if Codec.adler32hex(json) ~= sum then return nil, "damaged" end
  return Codec.parse(json)
end

-- Tokens ----------------------------------------------------------------------------------------

-- A token's parts in order, each but the last ended by ", ", and how to take them apart again. Only the name may have
-- ", " in it, so the others are counted from the end.
local TOKENS = {
  Feat = { parts = { "name" }, pattern = "^(.+)$" },
  Fish = { parts = { "name", "grade", "weight" }, pattern = "^(.+), (.-), (.-)$" },
}

-- A part as a token can hold it, "" if nothing is left. What this gives, it leaves as it is.
local function clean(v, isName)
  if type(v) ~= "string" then return "" end
  v = gsub(v, "[%z\1-\31\127|%[%]]", "")
  if not isName then v = gsub(v, ", +", ",") end
  v = trim(v)
  if #v > TUNE.partBytes then
    local last = TUNE.partBytes
    -- A UTF-8 character has at most 3 bytes of 128 to 191 after its first. Do not cut before one of those.
    while last > TUNE.partBytes - 3 and floor(byte(v, last + 1) / 64) == 2 do last = last - 1 end
    v = trim(sub(v, 1, last))
  end
  return v
end

function Codec.token(kind, fields)
  local form = TOKENS[kind]
  if not form then return nil, "kind" end
  local parts = {}
  for i, name in ipairs(form.parts) do
    parts[i] = clean(fields and fields[name], name == "name")
    if parts[i] == "" then return nil, name end
  end
  return "[" .. kind .. ": " .. concat(parts, ", ") .. "]"
end

function Codec.findTokens(line)
  local found, at = {}, 1
  if type(line) ~= "string" then return found end
  while true do
    local from, to, kind, body = find(line, "%[(%a+): ([^%[%]]*)%]", at)
    if not from then return found end
    local form, fields = TOKENS[kind], {}
    if form then
      for i, text in ipairs({ match(body, form.pattern) }) do fields[form.parts[i]] = text end
      -- Only what the writer gives for these parts is a token. That is every rule of clean, with no second copy here.
      if Codec.token(kind, fields) == sub(line, from, to) then
        found[#found + 1] = { from = from, to = to, kind = kind, fields = fields }
      end
    end
    at = to + 1
  end
end
