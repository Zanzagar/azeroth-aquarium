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

-- Reading back. What is read is text a stranger pasted: every refusal is nil and a reason, never an error.
local function gives(reason, what, value, why)
  if value ~= nil or why ~= reason then
    error(("%s: expected nil and %s, got %s and %s"):format(what, reason, tostring(value):sub(1, 80), tostring(why)), 2)
  end
end

T.describe("AAQ 1: reading Base64", function()
  T.it("reads RFC 4648 section 10's test vectors, and every byte value", function()
    for _, case in ipairs({ { "", "" }, { "f", "Zg==" }, { "fo", "Zm8=" }, { "foo", "Zm9v" }, { "foob", "Zm9vYg==" },
      { "fooba", "Zm9vYmE=" }, { "foobar", "Zm9vYmFy" } }) do
      T.eq(Codec.unbase64(case[2]), case[1], case[2])
    end
    local all = {}
    for b = 0, 255 do all[#all + 1] = string.char(b) end
    all = table.concat(all)
    T.eq(Codec.unbase64(Codec.base64(all)), all, "all 256 bytes; the writer's own test has the text")
  end)

  T.it("refuses wrong padding, unused bits that are set, and anything outside the alphabet", function()
    for _, text in ipairs({ "Z", "Zg", "Zg=", "Zg===", "Z===", "====", "=", "Zg==Zg==", "=Zg=", "Zg=v", "Zm9v=", "Zm9v====",
      "Zh==", "Zo==", "Zm9=", "Zm+=", "Zm 9", "Zm9v\n", "Zm9v    ", "Zm9-", "Zm9_", "Zm9\0", "Zm9\195" }) do
      gives("base64", ("%q"):format(text), Codec.unbase64(text))
    end
    gives("base64", "no text", Codec.unbase64(nil))
    gives("base64", "a table", Codec.unbase64({}))
  end)

  T.it("reads 64 KB of it and says limit past that", function()
    T.eq(#Codec.unbase64(("Zm9v"):rep(16384)), 49152)
    gives("limit", "four more", Codec.unbase64(("Zm9v"):rep(16385)))
  end)
end)

T.describe("AAQ 1: reading canonical JSON", function()
  T.it("reads whole numbers up to 2^53 - 1 either way, and both booleans", function()
    for _, case in ipairs({ { "0", 0 }, { "7", 7 }, { "-3", -3 }, { "10", 10 }, { "2147483648", 2147483648 },
      { "-2147483649", -2147483649 }, { "9007199254740991", 9007199254740991 },
      { "-9007199254740991", -9007199254740991 }, { "true", true }, { "false", false } }) do
      local value, why = Codec.parse(case[1])
      T.eq(value, case[2], case[1])
      T.eq(why, nil, case[1])
    end
  end)

  T.it("reads the writer's -0 as a negative zero, which is written as -0 again", function()
    local value = Codec.parse("-0")
    T.eq(1 / value, -math.huge)
    T.eq(Codec.json(value), "-0")
  end)

  T.it("refuses every other spelling of a number, and the first whole numbers past the range", function()
    for _, text in ipairs({ "1.5", "1.0", "1e3", "1E3", "01", "00", "-01", "-00", "-", "--1", "+1", ".5", "1.", "0x10", "NaN",
      "nan", "inf", "Infinity", "-Infinity", "9007199254740992", "-9007199254740992", "9007199254740993",
      ("9"):rep(400) }) do
      gives("json", text, Codec.parse(text))
    end
  end)

  T.it("reads strings with the writer's own escapes, and every other byte as it stands", function()
    local bytes = {}
    for b = 0, 255 do bytes[#bytes + 1] = string.char(b) end
    bytes = table.concat(bytes)
    T.eq(Codec.parse(Codec.json(bytes)), bytes, "all 256 bytes; the writer's own test has the text")
    T.eq(Codec.parse('"a\\"b\\\\c/\\n\\u0000\\u001f\127\195\169"'), 'a"b\\c/\n\0\31\127\195\169')
    T.eq(Codec.parse('""'), "")
  end)

  T.it("refuses an escape that the writer never writes, a raw control byte, and a string that does not end", function()
    for _, text in ipairs({ '"\\/"', '"\\a"', '"\\u0041"', '"\\u000a"', '"\\u0022"', '"\\u001F"', '"\\u00e9"', '"\\u1"',
      '"\\u"', '"\\', '"\\"', '"', '"abc', '"a\nb"', '"a\0b"', '"a\31b"', "'a'", "abc" }) do
      gives("json", ("%q"):format(text), Codec.parse(text))
    end
  end)

  T.it("refuses null, nothing, spaces, more after the value, and what is no text", function()
    for _, text in ipairs({ "null", "nil", "", " ", " 1", "1 ", "1\n", "1,", "12-", "truefalse", "tru", "True", '"a""b"', "1\0" }) do
      gives("json", ("%q"):format(text), Codec.parse(text))
    end
    gives("json", "no text", Codec.parse(nil))
    gives("json", "a number", Codec.parse(12))
  end)
end)

T.describe("AAQ 1: reading arrays and objects", function()
  T.it("reads them at every depth, [] as an empty table, and keys in the writer's byte order", function()
    T.deepEq(Codec.parse('[3,"two",[1],[],{"a":[]},false]'), { 3, "two", { 1 }, {}, { a = {} }, false })
    T.deepEq(Codec.parse('{"":9,"B":3,"_":4,"a":2,"a\\u0000":5,"aa":6,"z":{"Zed":1,"_x":2,"capacity":3},"~":8,"\195\169":7}'),
      { a = 2, B = 3, _ = 4, ["a\0"] = 5, aa = 6, ["\195\169"] = 7, ["~"] = 8, [""] = 9,
        z = { Zed = 1, _x = 2, capacity = 3 } })
    T.deepEq(Codec.parse('{"1":"a","2":"b"}'), { ["1"] = "a", ["2"] = "b" }, "keys stay strings")
  end)

  T.it("refuses {}, which the writer never writes: an empty table is []", function()
    for _, text in ipairs({ "{}", "[{}]", '{"a":{}}' }) do gives("json", text, Codec.parse(text)) end
  end)

  T.it("refuses a key that comes twice, and keys out of byte order", function()
    for _, text in ipairs({ '{"a":1,"a":2}', '{"a":1,"a":1}', '{"b":1,"a":2}', '{"a":1,"B":2}', '{"aa":1,"a":2}',
      '{"a":1,"b":2,"a":3}', '{"\195\169":1,"z":2}', '[{"a":[{"b":1,"a":2}]}]' }) do
      gives("json", text, Codec.parse(text))
    end
  end)

  T.it("refuses null in them, spaces between the parts, missing or spare commas, and one that does not close", function()
    for _, text in ipairs({ "[null]", '{"a":null}', "[1, 2]", "[ 1]", "[1 ]", "[ ]", '{"a": 1}', '{"a" :1}', '{ "a":1}', '{"a":1, "b":2}',
      '{"a":1 }', "[1,]", "[,1]", "[,]", "[1,,2]", "[1 2]", '["a""b"]', '{"a":1,}', '{,"a":1}', '{"a":1"b":2}', '{"a"}', '{"a":}',
      '{"a",1}', "{1:2}", '{a:1}', '{"a"=1}', "[", "[1", "[1,", "{", '{"a"', '{"a":', '{"a":1', '{"a":1,', "]", "}", "[1}",
      '{"a":1]', "[1]]", "[1][2]", '{"a":1}{"b":2}' }) do
      gives("json", text, Codec.parse(text))
    end
  end)

  T.it("reads tables 8 deep and no deeper", function()
    local eight = Codec.parse(("["):rep(8) .. ("]"):rep(8))
    T.deepEq(eight, { { { { { { { {} } } } } } } })
    T.eq(Codec.parse(('{"a":'):rep(8) .. "1" .. ("}"):rep(8)).a.a.a.a.a.a.a.a, 1)
    gives("limit", "nine arrays", Codec.parse(("["):rep(9) .. ("]"):rep(9)))
    gives("limit", "nine objects", Codec.parse(('{"a":'):rep(9) .. "1" .. ("}"):rep(9)))
    gives("limit", "60,000 open brackets", Codec.parse(("["):rep(60000)))
    T.eq(#Codec.parse("[" .. ("[],"):rep(20) .. "[]]"), 21, "side by side is not deep")
  end)

  T.it("reads 20,000 values and no more, the tables among them counted", function()
    T.eq(#Codec.parse("[" .. ("0,"):rep(19998) .. "0]"), 19999)
    gives("limit", "one more", Codec.parse("[" .. ("0,"):rep(19999) .. "0]"))
    gives("limit", "tables", Codec.parse("[" .. ("[],"):rep(19999) .. "[]]"))
  end)

  T.it("reads 64 KB of JSON and says limit past that", function()
    T.eq(#Codec.parse('"' .. ("a"):rep(65534) .. '"'), 65534)
    gives("limit", "one byte more", Codec.parse('"' .. ("a"):rep(65535) .. '"'))
  end)
end)

T.describe("AAQ 1: one spelling for one payload", function()
  T.it("a JSON with one byte changed, dropped or put in is refused, or it is the writer's own text for what it gives", function()
    local read, refused = 0, 0
    local function check(text)
      local value, why = Codec.parse(text)
      if value == nil then
        refused = refused + 1
        T.eq(why, "json", text)
      else
        read = read + 1
        T.eq(Codec.json(value), text)
      end
    end
    local text = '{"a":[1,-20,{"b":"x\\n\\u0001y","c":true},[],0],"b":"","c":-0,"dd":false}'
    check(text)
    for i = 1, #text do
      local before, after = text:sub(1, i - 1), text:sub(i + 1)
      check(before .. after)
      for c in ('0-9a"\\,:[]{} /.e\n'):gmatch(".") do
        check(before .. c .. after)
        check(text:sub(1, i) .. c .. after)
      end
    end
    T.truthy(read > 200 and refused > 1000, read .. " read, " .. refused .. " refused")
  end)
end)

-- A line whose frame and checksum are right, whatever its JSON is.
local function framed(json) return "!AAQ:1!" .. Codec.base64(json) .. "!" .. Codec.adler32hex(json) end

T.describe("AAQ 1: reading a line", function()
  for _, g in ipairs({ GOLDEN.G1, GOLDEN.G2, GOLDEN.G3 }) do
    T.it("reads " .. g.name .. " back to its payload", function()
      local payload, why = Codec.importLine(g.line)
      T.deepEq(payload, g.payload)
      T.eq(why, nil)
    end)
  end

  T.it("trims spaces and line ends at both ends, and nothing else", function()
    local line = GOLDEN.G2.line
    for _, text in ipairs({ line .. "\n", line .. "\r\n", "  " .. line .. "  ", "\r\n \n" .. line .. " \r\n\r\n " }) do
      T.deepEq(Codec.importLine(text), GOLDEN.G2.payload)
    end
    for _, text in ipairs({ "\t" .. line, line .. "\t", "x" .. line, line .. "x", '"' .. line .. '"', line .. "!", line .. "\0",
      line .. " " .. line, line .. line, 'AzerothAquariumExport = "' .. line .. '"' }) do
      gives("frame", ("%q"):format(text), Codec.importLine(text))
    end
  end)

  T.it("says empty when there is nothing to read", function()
    for _, text in ipairs({ "", " ", "\r\n", " \n " }) do gives("empty", ("%q"):format(text), Codec.importLine(text)) end
    gives("empty", "no text", Codec.importLine(nil))
    gives("empty", "a table", Codec.importLine({ GOLDEN.G1.line }))
  end)

  T.it("says version for every other version, whatever follows it", function()
    for _, text in ipairs({ (GOLDEN.G1.line:gsub("1", "2", 1)), "!AAQ:2!", "!AAQ:2!a new frame? yes", "!AAQ:0!x!y", "!AAQ:10!",
      "!AAQ:11!e30=!00000001", "!AAQ:" .. ("9"):rep(400) .. "!" }) do
      gives("version", text, Codec.importLine(text))
    end
  end)

  T.it("says frame for what is no AAQ line, or for one whose checksum is not 8 lowercase hex digits", function()
    local body = GOLDEN.G1.line:sub(1, -9)
    for _, text in ipairs({ "hello", "!", "!AAQ:!", "!AAQ:x!", "!AAQ:-1!", "!AAQ:1", "!AAQ:2", "!AAQ:2x!", "x!AAQ:2!", "!AAQ:1!", "!AAQ:1!W10=", "!aaq:1!W10=!00000001",
      "AAQ:1!W10=!00000001", "! AAQ:1!W10=!00000001", body, body .. "b84d1fd", body .. "b84d1fdc0", body .. "B84D1FDC",
      body .. "b84d1fdg", body .. "b84d 1fdc", body .. "!b84d1fdc" }) do
      gives("frame", text, Codec.importLine(text))
    end
  end)

  T.it("says base64 for spaces, line ends and wrong padding inside it", function()
    for _, base64 in ipairs({ "W 10=", "W10= ", " W10=", "W1\n0=", "W1\r\n0=", "W10", "W10==", "W10=W10=", "W11=", "W1-=", "W1\0=" }) do
      gives("base64", ("%q"):format(base64), Codec.importLine("!AAQ:1!" .. base64 .. "!00000001"))
    end
  end)

  T.it("says json when the checksum is right but this format has no such JSON", function()
    for _, json in ipairs({ "", "{}", "null", '{"v":1.5}', '{"v": 1}', '{"v":1,"a":2}', '{"v":1,"v":1}', '{"v":01}', '{"v":NaN}',
      '{"v":null}', "\239\187\191[]" }) do
      gives("json", json, Codec.importLine(framed(json)))
    end
    gives("limit", "nine deep", Codec.importLine(framed(("["):rep(9) .. ("]"):rep(9))))
    T.deepEq(Codec.importLine(framed("[-0]")), { 0 })
  end)

  T.it("reads 64 KB of text and says limit past it, spaces counted", function()
    local text = ("a"):rep(49138) -- 49,140 bytes of JSON: 65,520 of Base64, and 16 of frame
    local line = Codec.exportLine(text)
    T.eq(#line, 65536)
    T.truthy(Codec.importLine(line) == text, "all of it")
    gives("limit", "one space more", Codec.importLine(line .. " "))
    gives("limit", "65 KB of anything", Codec.importLine(("x"):rep(65 * 1024)))
    gives("limit", "65 KB of spaces", Codec.importLine((" "):rep(65 * 1024)))
  end)
end)

T.describe("AAQ 1: a line that was damaged on the way", function()
  local GOLDENS = { GOLDEN.G1, GOLDEN.G2, GOLDEN.G3 }
  local REASONS = { frame = true, version = true, base64 = true, damaged = true, empty = true }

  local function refused(text, what)
    local payload, why = Codec.importLine(text)
    if payload ~= nil or not REASONS[why] then error(what .. ": " .. tostring(payload) .. ", " .. tostring(why), 2) end
    return why
  end

  T.it("is refused at every place where one character was changed, dropped or doubled", function()
    local digits = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
    for _, g in ipairs(GOLDENS) do
      local line, seen = g.line, {}
      for i = 1, #line do
        local before, c, after = line:sub(1, i - 1), line:sub(i, i), line:sub(i + 1)
        local where = g.name .. ", byte " .. i
        local at = digits:find(c, 1, true) or 1
        for _, other in ipairs({ digits:sub(at % 64 + 1, at % 64 + 1), digits:sub((at + 30) % 64 + 1, (at + 30) % 64 + 1), "=", "!",
          " ", "\0" }) do
          if other ~= c then seen[refused(before .. other .. after, where .. " changed to " .. other)] = true end
        end
        refused(before .. after, where .. " dropped")
        refused(before .. c .. c .. after, where .. " doubled")
      end
      T.truthy(seen.frame and seen.version and seen.base64 and seen.damaged, "the changes reach every check")
    end
  end)

  T.it("is refused when it was cut, at every length", function()
    for _, g in ipairs(GOLDENS) do
      for n = 0, #g.line - 1 do
        T.eq(refused(g.line:sub(1, n), g.name .. " cut to " .. n), n == 0 and "empty" or "frame", g.name .. " cut to " .. n)
      end
    end
  end)

  T.it("says damaged when two characters changed places", function()
    local line = GOLDEN.G1.line
    gives("damaged", "the 1st and 2nd of the Base64", Codec.importLine((line:gsub("eyJh", "yeJh", 1))))
    gives("damaged", "another checksum", Codec.importLine(line:sub(1, -9) .. "b84d1fdd"))
  end)
end)

T.describe("AAQ 1: there and back", function()
  -- A small stream of its own (Park and Miller's), so that every run makes the same payloads.
  local seed = 20261225
  local function below(n)
    seed = seed * 16807 % 2147483647
    return seed % n
  end
  local WORDS = { "", "a", "Zed", "_x", "capacity", "1", "Jos\195\169", "\208\160\209\139\208\177\208\176", "\233\177\188", "\240\159\144\159",
    'say "hi"', "back\\slash", "line\nend\r\t\b\f", "\0\1\31\127", "\255\254", "a|cffff0000b|r", "{}[],:", "null", "!AAQ:1!" }
  local NUMBERS = { 0, 1, -1, 2147483647, 2147483648, -2147483649, 4294967296, 9007199254740991, -9007199254740991, 6291 }
  local function make(depth)
    local pick = below(depth < 5 and 10 or 6)
    if pick < 2 then return NUMBERS[below(#NUMBERS) + 1] end
    if pick < 5 then return WORDS[below(#WORDS) + 1] end
    if pick == 5 then return below(2) == 0 end
    local v = {}
    for i = 1, below(5) do
      v[pick < 8 and i or WORDS[below(#WORDS) + 1]] = make(depth + 1)
    end
    return v
  end

  T.it("500 payloads come back as they were, and give the same line again", function()
    local empties, tables = 0, 0
    for i = 1, 500 do
      local payload = { v = 1, seq = i, residents = make(0), tank = { make(1), make(1) } }
      local line = Codec.exportLine(payload)
      local back, why = Codec.importLine(line)
      T.eq(why, nil, "payload " .. i)
      T.deepEq(back, payload, "payload " .. i)
      T.eq(Codec.exportLine(back), line, "payload " .. i)
      if type(payload.residents) == "table" then
        tables = tables + 1
        if next(payload.residents) == nil then empties = empties + 1 end
      end
    end
    T.truthy(tables > 100 and empties > 10, tables .. " tables, " .. empties .. " of them empty")
  end)
end)

T.describe("a token for the chat", function()
  T.it("is plain text: feats.md section 9's for a feat, and the same frame for a fish", function()
    T.eq(Codec.token("Feat", { name = "Ten Legends" }), "[Feat: Ten Legends]")
    T.eq(Codec.token("Fish", { name = "Oily Blackmouth", grade = "Colossal", weight = "12.3 lb" }),
      "[Fish: Oily Blackmouth, Colossal, 12.3 lb]")
  end)

  T.it("drops pipes, brackets and control bytes from its parts, and spaces from their ends", function()
    T.eq(Codec.token("Feat", { name = " |cffff0000Ten|r [Legends]\r\n" }), "[Feat: cffff0000Tenr Legends]")
    T.eq(Codec.token("Fish", { name = "[[Big]] One\0\31\127", grade = "[Lunker]", weight = "|40 lb|" }), "[Fish: Big One, Lunker, 40 lb]")
    T.eq(Codec.token("Feat", { name = "Jos\195\169 (the 2nd)" }), "[Feat: Jos\195\169 (the 2nd)]")
  end)

  T.it("cuts a part at 48 bytes, never inside a UTF-8 character", function()
    local function name(text) return Codec.token("Feat", { name = text }):sub(8, -2) end
    local two, three, four = "\208\160", "\233\177\188", "\240\159\144\159"
    for _, case in ipairs({ { ("a"):rep(48), 48 }, { ("a"):rep(49), 48 }, { two:rep(30), 48 }, { "a" .. two:rep(30), 47 },
      { three:rep(20), 48 }, { "a" .. three:rep(20), 46 }, { "ab" .. three:rep(20), 47 }, { four:rep(20), 48 },
      { "a" .. four:rep(20), 45 }, { "ab" .. four:rep(20), 46 }, { "abc" .. four:rep(20), 47 },
      { ("a"):rep(47) .. " b", 47 }, { ("\128"):rep(60), 45 } }) do
      T.eq(name(case[1]), case[1]:sub(1, case[2]), ("%q"):format(case[1]))
    end
    T.eq(#Codec.token("Fish", { name = ("n"):rep(99), grade = ("g"):rep(99), weight = ("w"):rep(99) }), 156, "the longest token")
  end)

  T.it("keeps a comma in a name, and takes the space after one out of a grade or a weight, which ends them", function()
    T.eq(Codec.token("Fish", { name = "One, Two", grade = "Big, very", weight = "12,5 lb,   dry" }),
      "[Fish: One, Two, Big,very, 12,5 lb,dry]")
  end)

  T.it("is nil and the reason for another kind, or for a part that is missing or has nothing left", function()
    gives("kind", "another kind", Codec.token("Item", { name = "x" }))
    gives("kind", "small letters", Codec.token("feat", { name = "x" }))
    gives("kind", "no kind", Codec.token(nil, { name = "x" }))
    gives("name", "no parts", Codec.token("Feat"))
    gives("name", "no name", Codec.token("Feat", {}))
    gives("name", "nothing left", Codec.token("Feat", { name = " |[]\n " }))
    gives("grade", "a grade's number", Codec.token("Fish", { name = "x", grade = 6, weight = "1 lb" }))
    gives("weight", "no weight", Codec.token("Fish", { name = "x", grade = "Runt" }))
  end)
end)

T.describe("tokens in a chat line", function()
  T.it("none: an empty line, plain talk, other brackets", function()
    for _, line in ipairs({ "", "nice catch", "[Feat]", "Feat: Ten Legends", "[Item: Ten Legends]", "[1. General] hi", "(Feat: Ten Legends)" }) do
      T.deepEq(Codec.findTokens(line), {}, line)
    end
    T.deepEq(Codec.findTokens(nil), {}, "no text")
    T.deepEq(Codec.findTokens({}), {}, "a table")
  end)

  T.it("one: where its first and last bytes are, its kind and its parts", function()
    T.deepEq(Codec.findTokens("gz [Feat: Ten Legends]!"), { { from = 4, to = 22, kind = "Feat", fields = { name = "Ten Legends" } } })
    T.deepEq(Codec.findTokens("[Fish: One, Two, Lunker, 12,5 lb]"),
      { { from = 1, to = 33, kind = "Fish", fields = { name = "One, Two", grade = "Lunker", weight = "12,5 lb" } } })
  end)

  T.it("three, in the line's order, side by side or not", function()
    T.deepEq(Codec.findTokens("[Feat: A][Fish: B, Runt, 1 lb] and [Feat: A]"), {
      { from = 1, to = 9, kind = "Feat", fields = { name = "A" } },
      { from = 10, to = 30, kind = "Fish", fields = { name = "B", grade = "Runt", weight = "1 lb" } },
      { from = 36, to = 44, kind = "Feat", fields = { name = "A" } },
    })
  end)

  -- Everything found in a line, as text.
  local function texts(line)
    local out = {}
    for i, token in ipairs(Codec.findTokens(line)) do out[i] = line:sub(token.from, token.to) end
    return table.concat(out, " ")
  end

  T.it("a bracket inside or before one: only a whole token counts, the inner one here", function()
    T.eq(texts("[Feat: Ten [Feat: Ten Legends] Legends]"), "[Feat: Ten Legends]")
    T.eq(texts("[[Feat: Ten Legends]]"), "[Feat: Ten Legends]")
    T.eq(texts("[Feat: Ten [Big] Legends]"), "")
  end)

  T.it("a bracket that does not close: nothing, but a whole token after it is found", function()
    T.eq(texts("[Feat: Ten Legends"), "")
    T.eq(texts("[Feat: Ten Legends [Feat: Second]"), "[Feat: Second]")
    T.eq(texts("Feat: Ten Legends] [Feat: Second]"), "[Feat: Second]")
  end)

  T.it("a colour code inside one: nothing; around one: the token without it", function()
    T.eq(texts("[Feat: |cffff0000Ten Legends|r]"), "")
    T.eq(texts("[Fish: B, |cffff0000Lunker|r, 1 lb]"), "")
    T.deepEq(Codec.findTokens("|cffff0000[Feat: Ten Legends]|r"),
      { { from = 11, to = 29, kind = "Feat", fields = { name = "Ten Legends" } } })
  end)

  T.it("what Codec.token never writes: nothing, and a whole token after it is found", function()
    for _, bad in ipairs({ "[feat: A]", "[Feat:A]", "[Feat:  A]", "[Feat: A ]", "[Feat: ]", "[Feat : A]", "[ Feat: A]", "[Feat: A\n]", "[Feat: A\0]",
      "[Feat: " .. ("a"):rep(49) .. "]", "[Fish: A]", "[Fish: A, Runt]", "[Fish: A,Runt,1 lb]", "[Fish: , Runt, 1 lb]", "[Fish: A, , 1 lb]",
      "[Fish: A, Runt, ]", "[Fish: A, Runt,  1 lb]", "[Fish: A, Runt, " .. ("1"):rep(49) .. "]" }) do
      T.eq(texts(bad), "", bad)
      T.eq(texts(bad .. "[Feat: Second]"), "[Feat: Second]", bad)
    end
  end)

  T.it("300 made-up tokens in one line come back with the parts that were written", function()
    local pieces = { "a", "Z", "7", ",", ", ", " ", ".", ":", ": ", "[", "]", "|", "|c", "\195\169", "\233\177\188", "\n", "\0", "'", "-", "\255" }
    local seed = 31
    local function below(n)
      seed = seed * 16807 % 2147483647
      return seed % n
    end
    local function part()
      local out = {}
      for i = 1, 1 + below(30) do out[i] = pieces[below(#pieces) + 1] end
      return table.concat(out)
    end
    local line, written = {}, {}
    for i = 1, 300 do
      local kind = i % 2 == 0 and "Fish" or "Feat"
      local text = Codec.token(kind, { name = part() .. "n", grade = part() .. "g", weight = part() .. "w" })
      line[i], written[i] = text, text
    end
    line = table.concat(line, " and ")
    local found = Codec.findTokens(line)
    T.eq(#found, 300)
    for i, token in ipairs(found) do
      T.eq(line:sub(token.from, token.to), written[i])
      T.eq(Codec.token(token.kind, token.fields), written[i])
      for name, text in pairs(token.fields) do T.falsy(text:find("[%z\1-\31|%[%]]") or #text > 48, name) end
    end
  end)
end)

T.describe("the codec on its own", function()
  -- As the desktop companion loads it: no other file of ours, and no global but plain Lua's.
  local PLAIN = { string = string, table = table, math = math, type = type, pairs = pairs, ipairs = ipairs, tonumber = tonumber,
    tostring = tostring, rawget = rawget, error = error }

  T.it("writes and reads the golden lines, and tokens, with nothing else loaded", function()
    local chunk, ns = assert(loadfile("AzerothAquarium/Core/Codec.lua")), {}
    setfenv(chunk, setmetatable({}, { __index = function(_, name) return PLAIN[name] or error("it asked for " .. name, 2) end,
      __newindex = function(_, name) error("it set the global " .. name, 2) end }))
    chunk("AzerothAquarium", ns)
    for _, g in pairs(GOLDEN) do
      T.eq(ns.Codec.exportLine(g.payload), g.line, g.name)
      T.deepEq(ns.Codec.importLine(g.line), g.payload, g.name)
    end
    T.eq(#ns.Codec.findTokens(ns.Codec.token("Feat", { name = "Ten Legends" })), 1)
    local names = {}
    for name in pairs(ns) do names[#names + 1] = name end
    T.eq(table.concat(names, " "), "Codec")
  end)

  T.it("never takes seconds, whatever 64 KB of text it is given", function()
    local before = os.clock()
    gives("frame", "spaces inside", Codec.importLine("x" .. (" "):rep(65534) .. "x"))
    T.eq(#Codec.findTokens("[Fish: a, " .. (","):rep(65000) .. ", b]"), 0, "commas")
    T.eq(#Codec.findTokens(("[Feat: "):rep(9000)), 0, "open brackets")
    T.truthy(os.clock() - before < 1, "they took " .. os.clock() - before .. " s; about 0.01 s is right")
  end)
end)
