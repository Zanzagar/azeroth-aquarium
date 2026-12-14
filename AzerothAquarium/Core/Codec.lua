-- Pure codec for the AAQ 1 export line, the one line of our saved data that the desktop companion reads. The format is
-- docs/design/asap-plan.md Appendix B: "!AAQ:1!" .. Base64 of canonical JSON .. "!" .. the JSON's Adler-32. Canonical:
-- the same payload always gives the same bytes, so the tests here, the client's self-test and the companion's tests can
-- compare whole lines.
--   Codec.exportLine(payload) -> the line
--   Codec.json(v)             -> canonical JSON; raises on anything the format has no form for
--   Codec.base64(s), Codec.adler32hex(s)
local _, ns = ...

local Codec = {}
ns.Codec = Codec

local byte, format, gsub, sub = string.byte, string.format, string.gsub, string.sub
local concat, sort = table.concat, table.sort
local floor, min = math.floor, math.min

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
