-- Core/Wire.lua: the pure transport layer (codec, framing, reassembly, schemas, token bucket).
-- Implements docs/design/owner-forks.md#decided-social-2026-12-01. Evidence tier: stub-verified.
local T = ...
local W = dofile("tests/stubs/wow_env.lua")

local function wire()
  local env = W.new()
  local ns = W.loadAddon(env)
  return ns.Wire, ns
end

local function roundTrip(Wire, v)
  local s, err = Wire.Encode(v)
  T.truthy(s, "encode failed: " .. tostring(err))
  local back, derr = Wire.Decode(s)
  T.truthy(derr == nil, "decode failed: " .. tostring(derr))
  return back, s
end

T.describe("Wire codec", function()
  local Wire = wire()

  T.it("round-trips strings, integers and booleans", function()
    for _, v in ipairs({ "", "hello", "Old Ironjaw", "a;b|c~d", 0, 1, -1, 35, 36, 6358, -123456,
      1795000000, 2 ^ 53, -(2 ^ 53), true, false }) do
      T.eq(roundTrip(Wire, v), v, "round trip of " .. tostring(v))
    end
  end)

  T.it("writes every byte value as printable ASCII with no NUL, '|' or whitespace", function()
    local all = {}
    for b = 0, 255 do all[#all + 1] = string.char(b) end
    local s = table.concat(all)
    local back, enc = roundTrip(Wire, s)
    T.eq(back, s, "all 256 byte values survive")
    T.falsy(enc:find("[^\33-\123\125\126]"), "only bytes 0x21-0x7E other than '|' in " .. enc)
  end)

  T.it("round-trips non-integer numbers exactly", function()
    for _, v in ipairs({ 0.5, -1.5, 0.1, 1 / 3, 3.14159, 1e300, -1e-300, 5e-324, 2 ^ 53 + 2, 1e20, -(2 ^ 60) }) do
      T.eq(roundTrip(Wire, v), v, "round trip of " .. string.format("%.17g", v))
    end
  end)

  T.it("round-trips nested lists, records, sparse arrays and mixed keys", function()
    local v = { 1, "two", true, { x = 1, y = { false, "z" } }, [10] = "sparse", name = "Fin", [-3] = 0.25,
      [0] = { {}, { {} } } }
    T.deepEq(roundTrip(Wire, v), v)
    T.deepEq(roundTrip(Wire, { [2] = "b", [3] = "c" }), { [2] = "b", [3] = "c" }, "array with a hole at 1")
  end)

  T.it("writes the documented format: lists in order, record keys sorted, {} as an empty list", function()
    T.eq(Wire.Encode({ 1, "a", true }), "[I1Sa;T]")
    T.eq(Wire.Encode({ "a", 2, k = false }), "{I1Sa;I2I2Sk;F}")
    T.eq(Wire.Encode({}), "[]")
    T.eq(Wire.Encode({ zeta = -36, alpha = 0.5 }), "{Salpha;N1.-1Szeta;I-10}")
  end)

  T.it("is deterministic: the same table built in any order encodes identically", function()
    local a = {}; a.zeta = 1; a.alpha = 2; a[3] = "c"; a[1] = "a"; a.mid = { q = 1, b = 2 }; a["B"] = 0
    local b = {}; b.mid = { b = 2, q = 1 }; b[1] = "a"; b["B"] = 0; b.alpha = 2; b[3] = "c"; b.zeta = 1
    local ea = Wire.Encode(a)
    T.truthy(ea, "encodes")
    T.eq(ea, Wire.Encode(b))
  end)

  T.it("refuses functions, keys that are not integers or strings, cycles and deep nesting", function()
    T.eq(select(2, Wire.Encode(print)), "type:function")
    T.eq(select(2, Wire.Encode({ f = function() end })), "type:function")
    T.eq(select(2, Wire.Encode({ [1.5] = 1 })), "key")
    T.eq(select(2, Wire.Encode({ [true] = 1 })), "key")
    T.eq(select(2, Wire.Encode({ [{}] = 1 })), "key")
    local cyc = {}
    cyc.self = cyc
    T.eq(select(2, Wire.Encode(cyc)), "depth")
    local function nest(n)
      local top = {}
      local cur = top
      for _ = 2, n do cur[1] = {}; cur = cur[1] end
      return top
    end
    T.eq(Wire.Encode(nest(8)), "[[[[[[[[]]]]]]]]", "8 levels encode")
    T.eq(select(2, Wire.Encode(nest(9))), "depth")
    T.deepEq(Wire.Decode("[[[[[[[[]]]]]]]]"), nest(8), "8 levels decode")
    T.eq(select(2, Wire.Decode("[[[[[[[[[]]]]]]]]]")), "decode", "9 levels refused")
  end)

  T.it("decodes only canonical input", function()
    for _, bad in ipairs({
      "", "X", "TT", "T F", "I", "I-0", "I01", "IA", "I" .. string.rep("z", 12),
      "Sabc", "Sa b;", "Sa|b;", "S~41;", "S~4;", "S~zz;", "S~7e;",
      "I2gosa7pa2gx", -- 2^53 + 1 rounds to 2^53, whose canonical spelling ends in w (Codex pass 1)
      "I4xdkkfek4xs", -- 2^54 is exact, but above 2^53 a number travels as N
      "N2.-2", "N1.0", "N3.-1X", "N1.zzzzzz", "N1", "N1.",
      "{}", "{I1Sa;}", "{Sb;I1Sa;I2}", "{Sa;I1Sa;I2}", "{TI1}", "{N1.-1I1}", "{Sa;}",
      "[I1", "[I1]]", "]",
    }) do
      local v, err = Wire.Decode(bad)
      T.eq(v, nil, "rejects " .. bad)
      T.eq(err, "decode", "reason for " .. bad)
    end
  end)

  -- Park-Miller generator: products stay below 2^53, so it is exact in Lua 5.1 numbers.
  local function rng(seed)
    local state = seed
    return function(n)
      state = state * 16807 % 2147483647
      return state % n + 1
    end
  end

  T.it("never raises on garbage, and whatever decodes re-encodes to the same bytes", function()
    local pick = rng(20261201)
    local alphabet = "TFINS[]{};~.-0123456789abczAF|\0 xyz"
    local seeds = { Wire.Encode({ 1, "two", { x = 0.5, y = { true } }, name = "Fin" }), "[I1I2]", "{Sa;N1.-1}" }
    local decoded = 0
    for i = 1, 6000 do
      local s
      if i % 2 == 0 then
        local buf = {}
        for j = 1, pick(40) - 1 do
          local c = pick(#alphabet)
          buf[j] = alphabet:sub(c, c)
        end
        s = table.concat(buf)
      else -- mutate a valid encoding: change, drop or insert one byte
        s = seeds[pick(#seeds)]
        local at = pick(#s)
        local op = pick(3)
        local c = string.char(pick(256) - 1)
        if op == 1 then s = s:sub(1, at - 1) .. c .. s:sub(at + 1)
        elseif op == 2 then s = s:sub(1, at - 1) .. s:sub(at + 1)
        else s = s:sub(1, at) .. c .. s:sub(at + 1) end
      end
      local ok, v = pcall(Wire.Decode, s)
      T.truthy(ok, "Decode raised on " .. string.format("%q", s) .. ": " .. tostring(v))
      if v ~= nil then
        decoded = decoded + 1
        T.eq(Wire.Encode(v), s, "canonical re-encode")
      end
    end
    T.truthy(decoded > 20, "the fuzz reached valid inputs (" .. decoded .. ")")
  end)

  T.it("refuses NaN and infinities", function()
    for _, v in ipairs({ 0 / 0, math.huge, -math.huge }) do
      local s, err = Wire.Encode(v)
      T.eq(s, nil, "no encoding for " .. tostring(v))
      T.eq(err, "number")
    end
  end)
end)

T.describe("Wire schemas", function()
  local Wire = wire()
  local function registry()
    local r = Wire.newRegistry()
    r:Register("catch", { priority = "data", fields = {
      species = { type = "int", min = 1, max = 999999, required = true },
      name = { type = "string", maxLen = 12, pattern = "^[%a ]+$" },
      weight = { type = "number", min = 0, max = 1000 },
      shiny = { type = "boolean" },
      tags = { type = "list", maxItems = 3, items = { type = "string", maxLen = 4 } },
      pos = { type = "record", fields = { x = { type = "int", min = 0, max = 9, required = true } } },
    } })
    return r
  end

  T.it("accepts a payload that matches its type's schema", function()
    local r = registry()
    T.eq(r:Validate("catch", { species = 6358, name = "Old Ironjaw", weight = 12.25, shiny = false,
      tags = { "a", "bb", "ccc" }, pos = { x = 9 } }), true)
    T.eq(r:Validate("catch", { species = 1 }), true, "optional fields may be absent")
  end)

  T.it("rejects what the schema does not allow, naming the field", function()
    local r = registry()
    local cases = {
      { "nope", {}, "type" },
      { "catch", "x", "payload" },
      { "catch", { species = 5, extra = 1 }, "unknown:extra" },
      { "catch", { species = 5, [1] = 2 }, "unknown:1" },
      { "catch", {}, "missing:species" },
      { "catch", { species = "5" }, "type:species" },
      { "catch", { species = 5.5 }, "type:species" },
      { "catch", { species = 0 }, "range:species" },
      { "catch", { species = 1000000 }, "range:species" },
      { "catch", { species = 5, name = "abcdefghijklm" }, "length:name" },
      { "catch", { species = 5, name = "R2D2" }, "pattern:name" },
      { "catch", { species = 5, weight = -0.5 }, "range:weight" },
      { "catch", { species = 5, weight = 0 / 0 }, "range:weight" },
      { "catch", { species = 5, weight = "1" }, "type:weight" },
      { "catch", { species = 5, shiny = 1 }, "type:shiny" },
      { "catch", { species = 5, tags = { "a", "b", "c", "d" } }, "items:tags" },
      { "catch", { species = 5, tags = { "toolong" } }, "length:tags.1" },
      { "catch", { species = 5, tags = { [2] = "a" } }, "type:tags" },
      { "catch", { species = 5, tags = "a" }, "type:tags" },
      { "catch", { species = 5, pos = {} }, "missing:pos.x" },
      { "catch", { species = 5, pos = { x = 1, y = 2 } }, "unknown:pos.y" },
      { "catch", { species = 5, pos = 3 }, "type:pos" },
    }
    for _, c in ipairs(cases) do
      local ok, why = r:Validate(c[1], c[2])
      T.eq(ok, false, "rejects " .. c[3])
      T.eq(why, c[3])
    end
  end)

  T.it("ships a hello handshake and a tank-card placeholder", function()
    local r = Wire.newRegistry(Wire.SCHEMAS)
    T.eq(r:Validate("hello", { proto = 1, min = 1, addon = "0.1.0-dev", ask = true }), true)
    T.eq(select(2, r:Validate("hello", { proto = 1, min = 2, addon = "x" })), "range:min", "min above proto")
    T.eq(select(2, r:Validate("hello", { proto = 1, min = 1 })), "missing:addon")
    T.eq(select(2, r:Validate("hello", { proto = 1, min = 1, addon = "a b" })), "pattern:addon")
    T.eq(r:Validate("tank-card", {}), true)
    T.eq(select(2, r:Validate("tank-card", { fish = {} })), "unknown:fish", "fields come with the design")
    T.eq(r:Get("hello").priority, "control")
    T.eq(r:Get("tank-card").priority, "data")
  end)

  T.it("refuses to register a malformed type", function()
    local r = registry()
    T.raises(function() r:Register("catch", { priority = "data", fields = {} }) end, "twice")
    T.raises(function() r:Register("Bad", { priority = "data", fields = {} }) end, "name")
    T.raises(function() r:Register("abcdefghijklmnopq", { priority = "data", fields = {} }) end, "name")
    T.raises(function() r:Register("x", { priority = "urgent", fields = {} }) end, "priority")
    T.raises(function() r:Register("x", { priority = "data", fields = { s = { type = "string" } } }) end, "maxLen")
    T.raises(function() r:Register("x", { priority = "data", fields = { n = { type = "int", min = 1 } } }) end, "max")
    T.raises(function() r:Register("x", { priority = "data", fields = { l = { type = "list", maxItems = 2 } } }) end,
      "items")
    T.raises(function() r:Register("x", { priority = "data", fields = { f = { type = "function" } } }) end, "type")
  end)
end)

-- The guild messages of R3 (docs/design/gdd.md:586-593, K67). One byte, two or four, or any whole number a Lua number
-- holds exactly; tests/test_messages.lua has what the letters mean and which values make sense.
T.describe("Wire guild messages", function()
  local Wire = wire()
  local r = Wire.newRegistry(Wire.SCHEMAS)
  local BYTE, WORD, LONG, WHOLE = 2 ^ 8 - 1, 2 ^ 16 - 1, 2 ^ 32 - 1, 2 ^ 53 - 1

  -- Each field: least, most; then for a column how few and how many rows it may have. opt: may be left out.
  local TYPES = {
    profile = { priority = "data", fields = { l = { 1, BYTE }, t = { 0, BYTE, 5, 5 }, c = { 0, WORD }, o = { 0, 15 },
      f = { 0, WORD, opt = true }, w = { 0, BYTE, opt = true }, k = { 0, BYTE, opt = true } } },
    board = { priority = "data", even = "w", fields = { n = { 0, LONG }, s = { 0, LONG }, f = { 0, LONG }, t = { 0, LONG },
      c = { 0, LONG }, i = { 1, LONG, 0, 5 }, w = { 0, LONG, 0, 5 }, g = { 0, 7, 0, 5 } } },
    ["derby-open"] = { priority = "control", fields = { s = { 0, WHOLE }, t = { 0, WHOLE }, m = { 1, BYTE },
      d = { 0, LONG } } },
    ["derby-entry"] = { priority = "data", even = "n", fields = { n = { 1, WORD, 1, 5 }, i = { 1, LONG, 1, 5 },
      t = { 0, WHOLE, 1, 5 }, w = { 1, LONG, 1, 5 } } },
    ["derby-end"] = { priority = "control", fields = { h = { 0, LONG } } },
    feed = { priority = "data", fields = { i = { 1, LONG }, w = { 1, LONG }, g = { 1, 7 }, q = { 3, 5 } } },
  }

  local function rows(value, n)
    local list = {}
    for i = 1, n do list[i] = value end
    return list
  end

  -- A payload with every field at its least value (end 1) or its most (end 2), and with n rows, else the most it may have.
  local function payloadAt(fields, which, n)
    local p = {}
    for name, f in pairs(fields) do p[name] = f[3] and rows(f[which], n or f[4]) or f[which] end
    return p
  end

  local function eachField(check)
    for kind, spec in pairs(TYPES) do
      for name, f in pairs(spec.fields) do check(kind, spec, name, f, kind .. "." .. name) end
    end
  end

  local function refused(kind, spec, name, value, reason, where)
    local p = payloadAt(spec.fields, 2)
    p[name] = value
    local ok, why = r:Validate(kind, p)
    T.eq(ok, false, where)
    T.eq(why, reason, where)
  end

  T.it("speaks these types and no other, all in protocol 1", function()
    local known = { hello = true, ["tank-card"] = true }
    for kind, spec in pairs(TYPES) do
      known[kind] = true
      T.eq(r:Get(kind).priority, spec.priority, kind)
    end
    for kind in pairs(Wire.SCHEMAS) do T.truthy(known[kind], kind) end
    T.eq(Wire.PROTOCOL, 1)
    T.eq(Wire.MIN_PROTOCOL, 1)
  end)

  T.it("takes every field at both its ends, with the most rows and the fewest", function()
    for kind, spec in pairs(TYPES) do
      local fewest
      for _, f in pairs(spec.fields) do fewest = fewest or f[3] end
      for which = 1, 2 do
        for _, p in ipairs({ payloadAt(spec.fields, which), payloadAt(spec.fields, which, fewest) }) do
          local ok, why = r:Validate(kind, p)
          T.eq(why, nil, kind .. which)
          T.eq(ok, true, kind .. which)
        end
      end
    end
  end)

  T.it("refuses every field just past either end, of a wrong type, or missing", function()
    eachField(function(kind, spec, name, f, where)
      local function put(v)
        if not f[3] then return v end
        local list = rows(f[2], f[4])
        list[3] = v
        return list
      end
      local at = f[3] and name .. ".3" or name
      refused(kind, spec, name, put(f[1] - 1), "range:" .. at, where)
      refused(kind, spec, name, put(f[2] + 1), "range:" .. at, where)
      refused(kind, spec, name, put(1.5), "type:" .. at, where)
      refused(kind, spec, name, put("1"), "type:" .. at, where)
      refused(kind, spec, name, put(true), "type:" .. at, where)
      refused(kind, spec, name, f[3] and 1 or { 1 }, "type:" .. name, where)
      if f.opt then
        local p = payloadAt(spec.fields, 2)
        p[name] = nil
        T.eq(r:Validate(kind, p), true, where)
      else
        refused(kind, spec, name, nil, "missing:" .. name, where)
      end
    end)
  end)

  T.it("refuses a field it does not know", function()
    for kind, spec in pairs(TYPES) do refused(kind, spec, "z", 1, "unknown:z", kind) end
  end)

  T.it("refuses too many rows, too few, a hole, and columns of different lengths", function()
    eachField(function(kind, spec, name, f, where)
      if not f[3] then return end
      refused(kind, spec, name, rows(f[2], f[4] + 1), "items:" .. name, where)
      if f[3] > 0 then refused(kind, spec, name, rows(f[2], f[3] - 1), "items:" .. name, where) end
      refused(kind, spec, name, { [2] = f[2] }, "type:" .. name, where)
      if f[3] < f[4] then
        refused(kind, spec, name, rows(f[2], 4), "items:" .. (name == "i" and spec.even or name), where)
      end
    end)
  end)
end)

T.describe("Wire framing and reassembly", function()
  local Wire = wire()
  local function registry()
    local r = Wire.newRegistry(Wire.SCHEMAS)
    r:Register("blob", { priority = "data", fields = { text = { type = "string", maxLen = 5000, required = true } } })
    return r
  end
  local function receiver(r, opts) return Wire.newReceiver(r or registry(), opts) end

  T.it("splits a payload into parts of at most 255 bytes, each with a v:type:id:part:total header", function()
    local parts = Wire.Pack(registry(), "blob", { text = string.rep("a", 1000) }, 1295)
    T.eq(#parts, 5)
    T.eq(#parts[1], 255)
    T.eq(#parts[4], 255)
    T.eq(#parts[5], 60)
    T.eq(parts[1]:sub(1, 14), "1:blob:zz:1:5:")
    T.eq(parts[5]:sub(1, 14), "1:blob:zz:5:5:")
    T.eq(Wire.Pack(registry(), "hello", { proto = 1, min = 1, addon = "0.1.0-dev" }, 0)[1],
      "1:hello:0:1:1:{Saddon;S0.1.0-dev;Smin;I1Sproto;I1}")
  end)

  T.it("refuses to pack what the schema refuses, an unknown type, a bad id or more than 16 parts", function()
    local r = registry()
    T.eq(select(2, Wire.Pack(r, "blob", { text = 5 }, 1)), "type:text")
    T.eq(select(2, Wire.Pack(r, "nope", {}, 1)), "type")
    T.eq(select(2, Wire.Pack(r, "blob", { text = "x" }, 36 ^ 4)), "id")
    T.eq(select(2, Wire.Pack(r, "blob", { text = "x" }, -1)), "id")
    T.eq(#Wire.Pack(r, "blob", { text = string.rep("b", 3700) }, 1), 16, "16 parts still fit")
    T.eq(select(2, Wire.Pack(r, "blob", { text = string.rep("b", 3900) }, 1)), "too-large")
  end)

  T.it("delivers a one-part message at once", function()
    local r = registry()
    local msg = receiver(r):Receive("Ann Lee", Wire.Pack(r, "hello", { proto = 1, min = 1, addon = "x" }, 7)[1], 0)
    T.eq(msg.type, "hello")
    T.eq(msg.id, 7)
    T.deepEq(msg.payload, { proto = 1, min = 1, addon = "x" })
  end)

  T.it("reassembles out-of-order and duplicated parts exactly once", function()
    local r = registry()
    local text = string.rep("0123456789", 100)
    local parts = Wire.Pack(r, "blob", { text = text }, 42)
    local rx = receiver(r)
    local got = {}
    for _, i in ipairs({ 3, 1, 1, 5, 2, 4 }) do
      local msg, why = rx:Receive("Ann Lee", parts[i], 10)
      got[#got + 1] = msg and "msg" or why
    end
    T.deepEq(got, { "pending", "pending", "dup", "pending", "pending", "msg" })
    T.eq(select(2, rx:Receive("Ann Lee", parts[4], 11)), "dup", "a late copy of a finished message")
    T.eq(rx:Stats().pending, 0, "nothing left buffered")
  end)

  T.it("keeps senders apart and delivers a message sent on two routes once", function()
    local r = registry()
    local parts = Wire.Pack(r, "blob", { text = string.rep("x", 500) }, 9)
    local rx = receiver(r)
    T.eq(select(2, rx:Receive("Ann Lee", parts[1], 0)), "pending")
    T.eq(select(2, rx:Receive("Bob Ray", parts[2], 0)), "pending")
    T.eq(select(2, rx:Receive("Bob Ray", parts[1], 0)), "pending")
    T.eq(rx:Receive("Ann Lee", parts[2], 0) ~= nil, false, "Ann has parts 1 and 2 of 3")
    T.eq(rx:Receive("Ann Lee", parts[3], 0).payload.text, string.rep("x", 500))
    T.eq(rx:Receive("Bob Ray", parts[3], 0).payload.text, string.rep("x", 500))
    for i = 1, 3 do T.eq(select(2, rx:Receive("Bob Ray", parts[i], 1)), "dup", "second route part " .. i) end
  end)

  T.it("restarts a reassembly when a part contradicts it (a reused id)", function()
    local r = registry()
    local old = Wire.Pack(r, "blob", { text = string.rep("o", 400) }, 5)
    local new = Wire.Pack(r, "blob", { text = string.rep("n", 400) }, 5)
    local rx = receiver(r)
    rx:Receive("Ann Lee", old[1], 0)
    T.eq(select(2, rx:Receive("Ann Lee", new[1], 1)), "pending")
    T.eq(rx:Receive("Ann Lee", new[2], 1).payload.text, string.rep("n", 400))
  end)

  T.it("drops a reassembly that goes quiet for longer than the timeout", function()
    local r = registry()
    local parts = Wire.Pack(r, "blob", { text = string.rep("t", 400) }, 3)
    local rx = receiver(r, { timeout = 30 })
    rx:Receive("Ann Lee", parts[1], 0)
    T.eq(select(2, rx:Receive("Ann Lee", parts[2], 31)), "pending", "part 1 expired, so part 2 waits alone")
    T.eq(rx:Stats().pending, 1)
    local rx2 = receiver(r, { timeout = 30 })
    rx2:Receive("Ann Lee", parts[1], 0)
    T.truthy(rx2:Receive("Ann Lee", parts[2], 29.5), "just inside the timeout")
    local rx3 = receiver(r, { timeout = 30 })
    rx3:Receive("Ann Lee", parts[1], 0)
    rx3:Receive("Bob Ray", "1:hello:1:1:1:[]", 29.6) -- other traffic runs the periodic sweep
    T.eq(select(2, rx3:Receive("Ann Lee", parts[2], 30.3)), "pending", "expired even between sweeps")
  end)

  T.it("enforces part, byte and concurrency limits", function()
    local r = registry()
    local function blob(id, n) return Wire.Pack(r, "blob", { text = string.rep("z", n or 400) }, id) end
    local rx = receiver(r, { maxPerSender = 2, maxPending = 3, maxBytes = 600 })
    rx:Receive("Ann Lee", blob(1)[1], 0)
    rx:Receive("Ann Lee", blob(2)[1], 0)
    T.eq(select(2, rx:Receive("Ann Lee", blob(3)[1], 0)), "limit-sender")
    rx:Receive("Bob Ray", blob(4)[1], 0)
    T.eq(select(2, rx:Receive("Cy Doe", blob(5)[1], 0)), "limit-total")
    local big = blob(6, 1000)
    local rx2 = receiver(r, { maxBytes = 600 })
    rx2:Receive("Ann Lee", big[1], 0)
    rx2:Receive("Ann Lee", big[2], 0)
    T.eq(select(2, rx2:Receive("Ann Lee", big[3], 0)), "limit-bytes")
    T.eq(rx2:Stats().pending, 0, "the oversized reassembly is freed")
    T.eq(select(2, rx:Receive("Ann Lee", "1:blob:1:1:h:" .. string.rep("z", 100), 0)), "bounds", "17 parts")
    T.eq(select(2, rx:Receive("Ann Lee", "1:blob:1:3:2:zz", 0)), "bounds", "part beyond total")
    T.eq(select(2, rx:Receive("Ann Lee", "1:blob:1:0:2:zz", 0)), "bounds", "part 0")
    T.eq(select(2, rx:Receive("Ann Lee", "1:blob:1:1:2:", 0)), "bounds", "empty part")
    local rx3 = receiver(r, { maxPendingBytes = 500 })
    rx3:Receive("Ann Lee", blob(7)[1], 0)
    rx3:Receive("Bob Ray", blob(8)[1], 0)
    T.eq(select(2, rx3:Receive("Cy Doe", blob(9)[1], 0)), "limit-total", "buffered bytes capped")
    T.eq(rx3:Stats().pending, 2, "the refused reassembly is not kept")
    T.eq(rx3:Stats().pendingBytes, 484)
    local small = receiver(r, { maxBytes = 10 })
    local hello = Wire.Pack(r, "hello", { proto = 1, min = 1, addon = "x" }, 1)[1]
    T.eq(select(2, small:Receive("Ann Lee", hello, 0)), "limit-bytes", "a one-part message too (Codex pass 3)")
  end)

  T.it("defaults to 4 open reassemblies a sender, a 30 s timeout and 60 s of duplicate memory", function()
    local r = registry()
    local rx = receiver(r)
    local function first(id) return Wire.Pack(r, "blob", { text = string.rep("d", 400) }, id)[1] end
    for id = 1, 4 do T.eq(select(2, rx:Receive("Ann Lee", first(id), 0)), "pending", "reassembly " .. id) end
    T.eq(select(2, rx:Receive("Ann Lee", first(5), 0)), "limit-sender", "a fifth")
    local parts = Wire.Pack(r, "blob", { text = string.rep("e", 400) }, 6)
    local rx2 = receiver(r)
    rx2:Receive("Bob Ray", parts[1], 0)
    T.truthy(rx2:Receive("Bob Ray", parts[2], 30), "30 s is still inside")
    local rx3 = receiver(r)
    rx3:Receive("Bob Ray", parts[1], 0)
    T.eq(select(2, rx3:Receive("Bob Ray", parts[2], 30.5)), "pending", "30.5 s is past it")
    local hello = Wire.Pack(r, "hello", { proto = 1, min = 1, addon = "x" }, 9)[1]
    local rx4 = receiver(r)
    rx4:Receive("Cy Doe", hello, 0)
    T.eq(select(2, rx4:Receive("Cy Doe", hello, 59.5)), "dup", "remembered for 60 s")
    T.truthy(rx4:Receive("Cy Doe", hello, 60.5), "then forgotten")
  end)

  T.it("keeps a part that arrives when a capacity sweep frees its sender (Codex pass 1)", function()
    local r = registry()
    local function blob(id) return Wire.Pack(r, "blob", { text = string.rep("k", 400) }, id) end
    local rx = receiver(r, { maxPending = 2, timeout = 30 })
    rx:Receive("Ann Lee", blob(1)[1], 0)
    rx:Receive("Bob Ray", blob(2)[1], 0)
    rx:Receive("Cy Doe", Wire.Pack(r, "hello", { proto = 1, min = 1, addon = "x" }, 3)[1], 30) -- sweep at 30
    local three = blob(4)
    T.eq(select(2, rx:Receive("Ann Lee", three[1], 30.5)), "pending", "the full table is swept, then the part is kept")
    T.eq(rx:Receive("Ann Lee", three[2], 31).payload.text, string.rep("k", 400), "and the message completes")
    T.deepEq({ rx:Stats().pending, rx:Stats().pendingBytes }, { 0, 0 }, "nothing stranded")
  end)

  T.it("treats a replay of parts it already holds as activity (Codex pass 1)", function()
    local r = registry()
    local parts = Wire.Pack(r, "blob", { text = string.rep("p", 2200) }, 11)
    T.eq(#parts, 10)
    local rx = receiver(r, { timeout = 30 })
    for i = 1, 8 do rx:Receive("Ann Lee", parts[i], 0) end
    local t = 26 -- the sender restarts at part 1 after a 26 s pause
    for i = 1, 8 do
      T.eq(select(2, rx:Receive("Ann Lee", parts[i], t)), "dup", "replayed part " .. i)
      t = t + 1.25
    end
    T.eq(select(2, rx:Receive("Ann Lee", parts[9], t)), "pending")
    T.eq(rx:Receive("Ann Lee", parts[10], t + 1.25).payload.text, string.rep("p", 2200))
  end)

  T.it("remembers at most maxRecent finished ids, forgetting the oldest first", function()
    local r = registry()
    local rx = receiver(r, { maxRecent = 3, recentTTL = 1000 })
    local function hello(id) return Wire.Pack(r, "hello", { proto = 1, min = 1, addon = "x" }, id)[1] end
    for round = 1, 3 do
      for id = 1, 5 do T.truthy(rx:Receive("Ann Lee", hello(id + round * 10), round), "fresh id") end
      T.eq(rx:Stats().recent, 3, "capped after round " .. round)
      T.eq(select(2, rx:Receive("Ann Lee", hello(round * 10 + 5), round)), "dup", "newest still remembered")
      T.truthy(rx:Receive("Ann Lee", hello(round * 10 + 1), round), "oldest forgotten")
    end
  end)

  -- Verifier wire-1: the duplicate memory was one FIFO for every sender, so another sender's lines
  -- (even undecodable ones) could push out a broadcast's id before its second route's copy arrived.
  local function base36(n)
    local digits, out = "0123456789abcdefghijklmnopqrstuvwxyz", ""
    repeat
      local d = n % 36
      out = digits:sub(d + 1, d + 1) .. out
      n = math.floor(n / 36)
    until n == 0
    return out
  end

  T.it("one sender's lines never push out another sender's remembered ids (verifier wire-1)", function()
    local r = registry()
    local rx = receiver(r, { maxRecent = 3, recentTTL = 1000 })
    local ann = Wire.Pack(r, "hello", { proto = 1, min = 1, addon = "x" }, 1)[1]
    T.truthy(rx:Receive("Ann Lee", ann, 0), "Ann's message")
    for id = 100, 109 do -- a valid header with a chunk that will not decode
      T.eq(select(2, rx:Receive("Bob Ray", "1:hello:" .. base36(id) .. ":1:1:x", 1)), "decode")
    end
    for id = 200, 204 do T.truthy(rx:Receive("Bob Ray", Wire.Pack(r, "hello", { proto = 1, min = 1, addon = "y" }, id)[1], 2)) end
    T.eq(select(2, rx:Receive("Ann Lee", ann, 3)), "dup", "Ann's second route copy")
    T.eq(select(2, rx:Receive("Bob Ray", Wire.Pack(r, "hello", { proto = 1, min = 1, addon = "y" }, 204)[1], 3)), "dup",
      "Bob's newest id is still his")
  end)

  T.it("remembers at most maxRecentSenders senders, forgetting the one heard from longest ago", function()
    local r = registry()
    local rx = receiver(r, { maxRecentSenders = 2, recentTTL = 1000 })
    local function hello(id) return Wire.Pack(r, "hello", { proto = 1, min = 1, addon = "x" }, id)[1] end
    T.truthy(rx:Receive("Ann Lee", hello(1), 0))
    T.truthy(rx:Receive("Bob Ray", hello(2), 1))
    T.eq(select(2, rx:Receive("Ann Lee", hello(1), 2)), "dup", "hearing Ann again makes her the recent one")
    T.truthy(rx:Receive("Cy Doe", hello(3), 3), "a third sender")
    T.eq(rx:Stats().recentSenders, 2)
    T.eq(select(2, rx:Receive("Ann Lee", hello(1), 4)), "dup", "Ann is still remembered")
    T.truthy(rx:Receive("Bob Ray", hello(2), 5), "Bob, heard longest ago, was forgotten")
  end)

  T.it("drops wrong versions, unknown types, bad headers, oversized lines and invalid payloads", function()
    local rx = receiver()
    local cases = {
      { "2:hello:1:1:1:[]", "version" },
      { "1:nope:1:1:1:[]", "type" },
      { "hello", "header" },
      { "1:Hello:1:1:1:[]", "header" },
      { "1:hello:01:1:1:[]", "header" },
      { "1:hello:1:1:1:" .. string.rep("z", 300), "header" },
      { "1:hello:7:1:1:{Sproto;I1", "decode" },
      { "1:hello:8:1:1:{Saddon;Sx;Smin;I2Sproto;I1}", "schema" },
      { "1:tank-card:9:1:1:{Sfish;[]}", "schema" },
    }
    for i, c in ipairs(cases) do
      local msg, why = rx:Receive("Ann Lee", c[1], i)
      T.eq(msg, nil, c[2])
      T.eq(why, c[2], "reason for " .. c[1]:sub(1, 40))
    end
    T.eq(select(2, rx:Receive(("x"):rep(65), "1:hello:1:1:1:[]", 0)), "sender")
    T.eq(select(2, rx:Receive("", "1:hello:1:1:1:[]", 0)), "sender")
  end)
end)

T.describe("Wire receiver under fuzz", function()
  local Wire = wire()
  local REASONS = { pending = true, dup = true, sender = true, header = true, version = true, type = true,
    bounds = true, ["limit-sender"] = true, ["limit-total"] = true, ["limit-bytes"] = true, decode = true,
    schema = true }

  T.it("never raises, answers only with known reasons, and stays inside its memory caps", function()
    local r = Wire.newRegistry(Wire.SCHEMAS)
    r:Register("blob", { priority = "data", fields = { text = { type = "string", maxLen = 5000 } } })
    -- Caps the fuzz reaches: it opens 3+ reassemblies, finishes 2 ids within one sender's memory and
    -- hears 3 valid senders, so 1 id per sender and 2 senders are both pressed (verifier wire-1).
    local rx = Wire.newReceiver(r, { maxPending = 3, maxPendingBytes = 600, maxRecent = 1, maxRecentSenders = 2 })
    local state = 4242
    local function pick(n)
      state = state * 16807 % 2147483647
      return state % n + 1
    end
    local valid = Wire.Pack(r, "blob", { text = string.rep("q", 300) }, 77) -- 2 parts, fits the byte cap
    local senders = { "Ann Lee", "Bob Ray", "Cy", "", 5, nil, string.rep("n", 70) }
    local heads = { "1:blob:", "1:hello:", "1:tank-card:", "2:blob:", "1:Blob:", "", "1:blob:zz:" }
    local delivered, peak, peakSenders = 0, 0, 0
    for i = 1, 8000 do
      local text
      local k = pick(4)
      if k == 1 then
        text = valid[pick(#valid)]
      elseif k == 2 then
        local p = valid[pick(#valid)]
        local at = pick(#p)
        text = p:sub(1, at - 1) .. string.char(pick(256) - 1) .. p:sub(at + 1)
      else
        local buf = { heads[pick(#heads)], tostring(pick(40) - 1), ":", tostring(pick(20) - 1), ":",
          tostring(pick(20) - 1), ":" }
        for _ = 1, pick(60) do buf[#buf + 1] = string.char(pick(256) - 1) end
        text = table.concat(buf)
        if pick(10) == 1 then text = text .. string.rep("w", 260) end
      end
      local ok, msg, why = pcall(rx.Receive, rx, senders[pick(7)], text, i * 0.25) -- 7: senders has a nil hole
      T.truthy(ok, "Receive raised: " .. tostring(msg))
      if msg then
        delivered = delivered + 1
        T.truthy(r:Validate(msg.type, msg.payload), "only valid payloads come out")
      else
        T.truthy(REASONS[why], "unknown reason " .. tostring(why))
      end
      local st = rx:Stats()
      T.truthy(st.pending <= 3 and st.pendingBytes <= 600 and st.recent <= 1 * 2 and st.recentSenders <= 2,
        "caps hold at step " .. i)
      peak = math.max(peak, st.pending)
      peakSenders = math.max(peakSenders, st.recentSenders)
    end
    T.truthy(delivered > 0, "some valid messages got through (" .. delivered .. ")")
    T.eq(peak, 3, "the fuzz pressed the reassembly cap")
    T.eq(peakSenders, 2, "the fuzz pressed the sender cap")
  end)
end)

T.describe("Wire token bucket", function()
  local Wire = wire()

  T.it("starts full, allows a burst of its capacity, then one token per 1/rate seconds", function()
    local b = Wire.newBucket(4, 0.8, 100)
    for i = 1, 4 do T.eq(b:Take(100), true, "burst token " .. i) end
    T.eq(b:Take(100), false, "burst spent")
    T.near(b:Wait(100), 1.25, 1e-9, "next token in 1.25 s")
    T.eq(b:Take(101.2), false, "not yet")
    T.eq(b:Take(101.25), true, "refilled")
    T.eq(b:Take(101.25), false)
    T.near(b:Wait(101.25), 1.25, 1e-9)
  end)

  T.it("accumulates fractions and never holds more than its capacity", function()
    local b = Wire.newBucket(4, 0.8, 0)
    b:Drain(0)
    T.near(b:Tokens(0.5), 0.4, 1e-9)
    T.near(b:Tokens(1.0), 0.8, 1e-9)
    T.eq(b:Take(1.25), true)
    T.near(b:Tokens(1000), 4, 1e-9, "capped at capacity")
    for _ = 1, 4 do b:Take(1000) end
    T.eq(b:Take(1000), false, "only 4 after a long idle")
    T.eq(b:Wait(1000) > 0, true)
  end)

  T.it("counts float dust as a whole token: ten 0.1-token seconds make one", function()
    local b = Wire.newBucket(1, 0.1, 0)
    b:Drain(0)
    for t = 1, 9 do T.eq(b:Take(t), false, "not at " .. t .. " s") end
    T.eq(b:Take(10), true, "0.1 added ten times is 0.9999999999999999")
  end)

  T.it("drains on demand and never mints tokens when the clock runs backwards", function()
    local b = Wire.newBucket(2, 1, 10)
    b:Drain(10)
    T.eq(b:Take(10), false, "drained")
    T.near(b:Wait(10), 1, 1e-9)
    T.eq(b:Take(5), false, "earlier clock: nothing")
    T.eq(b:Take(10.5), false, "still half a token")
    T.eq(b:Take(11), true, "one second after the drain")
    local full = Wire.newBucket(2, 1, 10)
    T.eq(full:Take(5), true, "an earlier clock takes nothing away either")
    local b2 = Wire.newBucket(1, 1, 10)
    b2:Drain(10)
    T.near(b2:Wait(5), 6, 1e-9, "from an earlier clock, the token is still due at 11 (Codex pass 2)")
  end)
end)
