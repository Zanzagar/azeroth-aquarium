-- Core/Codec.lua: the AAQ 1 export line's codec (docs/design/asap-plan.md Appendix B). Evidence: stub-verified.
-- No expected value here comes from the codec itself: the golden lines are Appendix B's, the other Base64 and checksum
-- values are RFC 4648's and Python's standard library's (json, base64, zlib), and the JSON is written out by hand.
local T = ...
local W = dofile("tests/stubs/wow_env.lua")
local GOLDEN = dofile("tests/aaq1_golden.lua")

local Codec = W.loadAddon((W.new())).Codec

T.describe("AAQ 1: the golden lines", function()
  for _, g in ipairs({ GOLDEN.G1, GOLDEN.G2, GOLDEN.G3 }) do
    T.it("writes " .. g.name .. ", byte for byte", function()
      T.eq(Codec.exportLine(g.payload), g.line)
    end)
  end
end)

T.describe("AAQ 1: canonical JSON", function()
  T.it("sorts object keys by byte value at every depth: a prefix first, then capitals, _, small letters, UTF-8", function()
    T.eq(Codec.json({ b = 1, a = 2, B = 3, _ = 4, ["a\0"] = 5, aa = 6, ["\195\169"] = 7, ["~"] = 8, [""] = 9,
      z = { Zed = 1, _x = 2, capacity = 3 } }),
      '{"":9,"B":3,"_":4,"a":2,"a\\u0000":5,"aa":6,"b":1,"z":{"Zed":1,"_x":2,"capacity":3},"~":8,"\195\169":7}')
  end)

  T.it("writes a table whose keys are exactly 1..n as an array, in order, and an empty table as []", function()
    T.eq(Codec.json({ 3, "two", { 1 }, {}, { a = {} }, false }), '[3,"two",[1],[],{"a":[]},false]')
    T.eq(Codec.json({ [3] = "c", [2] = "b", [1] = "a" }), '["a","b","c"]', "pairs visits this one as 3, 2, 1")
  end)

  T.it("escapes a quote, a backslash and every byte below 32, in keys too, and copies every other byte raw", function()
    local control, raw = {}, {}
    for b = 0, 31 do control[#control + 1] = string.char(b) end
    for b = 32, 255 do
      if b ~= 34 and b ~= 92 then raw[#raw + 1] = string.char(b) end
    end
    T.eq(Codec.json(table.concat(control)),
      '"\\u0000\\u0001\\u0002\\u0003\\u0004\\u0005\\u0006\\u0007\\b\\t\\n\\u000b\\f\\r\\u000e\\u000f'
      .. '\\u0010\\u0011\\u0012\\u0013\\u0014\\u0015\\u0016\\u0017\\u0018\\u0019\\u001a\\u001b\\u001c\\u001d\\u001e\\u001f"')
    T.eq(Codec.json(table.concat(raw)), '"' .. table.concat(raw) .. '"', "DEL and the bytes past 127 included")
    T.eq(Codec.json({ ['"\\\n'] = '"\\/' }), '{"\\"\\\\\\n":"\\"\\\\/"}')
  end)

  T.it("writes whole numbers in full, past 2^31 and up to 2^53 - 1 either way", function()
    T.eq(Codec.json({ 0, 7, -3, 2147483648, -2147483649, 9007199254740991, -9007199254740991 }),
      "[0,7,-3,2147483648,-2147483649,9007199254740991,-9007199254740991]")
  end)
end)

-- Two client differences that no output can show on this box: Lua's < on strings follows the C library's collation, and
-- every locale here collates in byte order (asap-plan.md S12); and the client's %d and %x take a 32-bit C long
-- (Capture/SelfTest.lua), where this Lua's is 64 bits wide. So these load the codec with one string function replaced.
local function withString(name, fake, fn)
  local real = string[name]
  rawset(string, name, fake)
  local ok, err = pcall(function()
    local ns = {}
    assert(loadfile("AzerothAquarium/Core/Codec.lua"))("AzerothAquarium", ns)
    fn(ns.Codec)
  end)
  rawset(string, name, real)
  if not ok then error(err, 0) end
end

T.describe("AAQ 1: what only the client would show", function()
  T.it("the key order comes from string.byte, never from <: with string.byte mirrored, the order is mirrored", function()
    local real = string.byte
    withString("byte", function(...)
      local b = { real(...) }
      for i = 1, #b do b[i] = 255 - b[i] end
      return unpack(b)
    end, function(mirrored)
      T.eq(mirrored.json({ Zed = 1, _x = 2, capacity = 3 }), '{"capacity":3,"_x":2,"Zed":1}')
    end)
  end)

  T.it("no number past 31 bits goes through %d or %x, which the client would cut", function()
    local real = string.format
    withString("format", function(f, ...)
      local i = 0
      for conversion in f:gmatch("%%[^%a%%]*(%a)") do
        i = i + 1
        local n = select(i, ...)
        if conversion:find("[cdiouxX]") and (n >= 2 ^ 31 or n < -2 ^ 31) then
          error("%" .. conversion .. " of a number past 31 bits")
        end
      end
      return real(f, ...)
    end, function(strict)
      for _, g in pairs(GOLDEN) do T.eq(strict.exportLine(g.payload), g.line, g.name) end
    end)
  end)
end)

T.describe("AAQ 1: Base64 and the checksum", function()
  T.it("writes RFC 4648 section 10's test vectors, padding included", function()
    for _, case in ipairs({ { "", "" }, { "f", "Zg==" }, { "fo", "Zm8=" }, { "foo", "Zm9v" }, { "foob", "Zm9vYg==" },
      { "fooba", "Zm9vYmE=" }, { "foobar", "Zm9vYmFy" } }) do
      T.eq(Codec.base64(case[1]), case[2], "Base64 of " .. case[1])
    end
  end)

  T.it("writes every byte value with the standard alphabet, + and / included", function()
    local all = {}
    for b = 0, 255 do all[#all + 1] = string.char(b) end
    T.eq(Codec.base64(table.concat(all)), "AAECAwQFBgcICQoLDA0ODxAREhMUFRYXGBkaGxwdHh8gISIjJCUmJygpKissLS4vMDEyMzQ1Njc4OTo7"
      .. "PD0+P0BBQkNERUZHSElKS0xNTk9QUVJTVFVWV1hZWltcXV5fYGFiY2RlZmdoaWprbG1ub3BxcnN0dXZ3eHl6e3x9fn+AgYKDhIWGh4iJiouM"
      .. "jY6PkJGSk5SVlpeYmZqbnJ2en6ChoqOkpaanqKmqq6ytrq+wsbKztLW2t7i5uru8vb6/wMHCw8TFxsfIycrLzM3Oz9DR0tPU1dbX2Nna29zd"
      .. "3t/g4eLj5OXm5+jp6uvs7e7v8PHy8/T19vf4+fr7/P3+/w==")
  end)

  T.it("gives zlib's Adler-32 as 8 lowercase hex digits, leading zeros kept, however long the text", function()
    for _, case in ipairs({ { "the empty text", "", "00000001" }, { "one byte", "a", "00620062" },
      { "Wikipedia's example", "Wikipedia", "11e60398" }, { "sums past 65521", ("\255"):rep(6000), "a49759ea" },
      { "a sum that comes back to 0", ("\255"):rep(23382), "ada30000" } }) do
      T.eq(Codec.adler32hex(case[2]), case[3], case[1])
    end
  end)
end)

T.describe("AAQ 1: a full tank", function()
  T.it("of 123 residents fits in under 13 KB, and is the line Python's json, base64 and zlib write", function()
    local styles, residents = { [0] = "bottom", "midwater", "darter", "surface", "lurker", "drifter" }, {}
    for i = 1, 123 do residents[i] = { item = 6290 + i, q = i % 6, style = styles[i % 6] } end
    local line = Codec.exportLine({ v = 1, seq = 4096, savedAt = 1795000123, clockOffset = 0, addon = "v1.0.0",
      tank = { capacity = 123 }, residents = residents })
    T.truthy(#line < 13000, "the line is " .. #line .. " bytes")
    T.eq(#line, 6344)
    T.eq(line:sub(-9), "!01a59846")
  end)
end)

-- Anything the format has no form for raises, wherever it sits, so a bad export can never be written as a good one. The
-- pattern is the codec's own message: an error Lua happens to raise on the way would not show that it refused.
local function refuses(value, pattern, what)
  T.raises(function() return Codec.json(value) end, pattern, what)
  local payload = { v = 1, residents = { { item = value } } }
  T.raises(function() return Codec.exportLine(payload) end, pattern, what .. ", nested")
end

T.describe("AAQ 1: what the encoder refuses", function()
  T.it("a value with no JSON form here: a function or a coroutine, and nil on its own", function()
    refuses(function() end, "cannot write a function", "a function")
    refuses(coroutine.create(function() end), "cannot write a thread", "a coroutine")
    T.raises(function() return Codec.json(nil) end, "cannot write a nil", "nil")
  end)

  T.it("a number that is not whole, or that a Lua number no longer holds exactly (2^53 and beyond)", function()
    for _, case in ipairs({ { "a fraction", 1.5 }, { "a negative fraction", -0.25 }, { "NaN", 0 / 0 },
      { "infinity", math.huge }, { "minus infinity", -math.huge }, { "2^53", 2 ^ 53 }, { "-2^53", -2 ^ 53 } }) do
      refuses(case[2], "cannot write the number", case[1])
    end
  end)

  T.it("a key that is not a string: a lone number, a boolean, a hole in an array, array and object keys mixed", function()
    for _, case in ipairs({ { "key 0", { [0] = "x" } }, { "a fractional key", { [1.5] = "x" } },
      { "a boolean key", { [true] = "x" } }, { "a hole", { "a", nil, "c" } }, { "a mixed table", { "a", "b", x = "c" } },
      -- Reading v[i] instead of rawget counts a fallback as an array slot and drops the real string key.
      { "a synthetic slot", setmetatable({ "a", x = "c" }, { __index = { [2] = "b" } }) } }) do
      refuses(case[2], "cannot write a key", case[1])
    end
  end)
end)
