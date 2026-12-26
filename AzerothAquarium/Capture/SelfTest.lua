-- In-client self-test: known-answer vectors for the pure modules, run inside the real Forever client at
-- login (the quick set, about 2 ms here) and on /aquarium selftest (the full set, about 10 ms here). It
-- never raises; it records pass or fail, with what each failing check got and wanted, in
-- AzerothAquariumDB.capture.meta.selftest.
--
-- EXPECTED holds what the headless Lua 5.1 (tools/lua51) computes; tests/test_selftest.lua asserts that
-- on every run. So a check that fails in the client proves the client's Lua computes differently from
-- the headless one the sim is tested on. Where a vector also has an outside source it is named below.
-- Doubles are compared as exact integers (exact() below), never through the client's float printing.
-- Rolls.skewed and percentile are left out: they use `^`, which may differ in the last bit between
-- platforms (Sim/Rolls.lua's header). The weight in living.roll takes a plain product instead (Sim/CatchRoll.lua), and
-- before it is rounded it is 53.98 hundredths, 0.48 from the nearest edge, so no last bit can change it either.
local _, ns = ...
local Env = ns.Env

local SelfTest = {}
ns.SelfTest = SelfTest
ns.RegisterModule("SelfTest", SelfTest)

SelfTest.VERSION = 1

-- A double as exact integers: frexp's mantissa times 2^53 (an integer below 2^53), split into halves
-- that fit "%d" on a 32-bit C long, and the exponent. "hi.lo.exponent"; 0 is "0.0.0".
local TWO53, TWO26 = 9007199254740992, 67108864
local function exact(x)
  local m, e = math.frexp(x)
  local whole = m * TWO53
  local hi = math.floor(whole / TWO26)
  return ("%d.%d.%d"):format(hi, whole - hi * TWO26, e)
end

-- 4 bytes little-endian, as SMHasher stores each hash in its verification buffer.
local function le32(h)
  local floor = math.floor
  return string.char(h % 256, floor(h / 256) % 256, floor(h / 65536) % 256, floor(h / 16777216) % 256)
end

-- Gene definitions written for this test (not game data): sexed, complete and blended dominance, a
-- mutation table, two additive loci summed into a trait, and a linked pair.
local DEFS = {
  sexed = true,
  loci = {
    { name = "fin", kind = "discrete", alleles = { "F", "f" }, freq = { F = 0.5, f = 0.5 }, dominance = { "F", "f" },
      mutation = { rate = 0.05 } },
    { name = "hue", kind = "discrete", alleles = { "R", "W", "B" }, freq = { R = 0.4, W = 0.4, B = 0.2 },
      dominance = { { "R", "W" }, "B" }, blends = { { "R", "W", "pink" } } },
    { name = "s1", kind = "additive", alleles = { "+", "-" }, effects = { ["+"] = 1, ["-"] = 0 }, freq = { ["+"] = 0.5, ["-"] = 0.5 } },
    { name = "s2", kind = "additive", alleles = { "+", "-" }, effects = { ["+"] = 1, ["-"] = 0 }, freq = { ["+"] = 0.5, ["-"] = 0.5 } },
  },
  traits = { { name = "size", loci = { "s1", "s2" }, min = 0.5, max = 2 } },
  linkage = { { "fin", "s1", recombination = 0.1 } },
}

-- One complete-dominance and one blended locus, as in tests/test_genetics.lua's MENDEL.
local MENDEL = {
  loci = {
    { name = "fin", kind = "discrete", alleles = { "F", "f" }, freq = { F = 0.5, f = 0.5 },
      dominance = { "F", "f" }, labels = { F = "long", f = "short" } },
    { name = "hue", kind = "discrete", alleles = { "R", "W" }, freq = { R = 0.5, W = 0.5 },
      dominance = { { "R", "W" } }, labels = { R = "red", W = "white" }, blends = { { "R", "W", "pink" } } },
  },
}

-- A message type for the chunk check only; never sent.
local WIRE_SCHEMAS = { selftest = { priority = "data", fields = {
  s = { type = "string", maxLen = 1024 },
  i = { type = "list", maxItems = 16, items = { type = "int", min = -9007199254740992, max = 9007199254740992 } },
  f = { type = "list", maxItems = 8, items = { type = "number", min = -1e308, max = 1e308 } },
  b = { type = "boolean" },
} } }

-- The AAQ 1 export line's golden payloads G2 and G3 (docs/design/asap-plan.md Appendix B), for GDD probe P36. G3 is the
-- one in which a client difference would show: its keys Zed, _x and capacity sort otherwise under a typical locale's
-- collation, its numbers pass 2^31, and its addon string holds a quote, a backslash, control bytes and raw UTF-8.
local AAQ1_G2 = { v = 1, seq = 7, savedAt = 1795000123, clockOffset = -3, addon = "v0.1.0-beta1", tank = { capacity = 12 },
  residents = { { item = 6291, q = 1, style = "midwater" }, { item = 6358, q = 2, style = "darter" } } }
local AAQ1_G3 = { v = 1, seq = 4294967296, savedAt = 2147483648, clockOffset = -2147483649,
  addon = "q\"\\\n\t\1/\195\169", tank = { capacity = 12, _x = true, Zed = false }, residents = {} }

-- The facts of the first golden roll of tests/test_catchroll.lua. The character is made up.
local ROLL_FACTS = { character = "First-Last", item = 6291, time = 1766600000, n = 7, slot = 0, map = 1429 }

-- Every byte value twice: escapes, ';', '|', '~', NUL and UTF-8 all cross the codec.
local function allBytes()
  local chars = {}
  for i = 0, 255 do chars[#chars + 1] = string.char(i) end
  return string.rep(table.concat(chars), 2)
end

-- A polynomial checksum of a string, exact in doubles (all values stay below 2^53).
local function checksum(s)
  local h = 0
  for i = 1, #s do h = (h * 131 + s:byte(i)) % 2147483647 end
  return h
end

-- Each check returns a string compared with EXPECTED[name].
-- slow = true: left out of the quick set run at login.
SelfTest.CHECKS = {
  { name = "rolls.murmur3", slow = true, run = function()
    -- SMHasher's VerificationTest for MurmurHash3_x86_32 (src/KeysetTest.cpp): hash the first i bytes of
    -- 0, 1, ..., 255 with seed 256 - i, then hash the 256 results with seed 0.
    local R = ns.Rolls
    local key, hashes = {}, {}
    for i = 0, 255 do
      hashes[#hashes + 1] = le32(R.murmur3(table.concat(key), 256 - i))
      key[#key + 1] = string.char(i)
    end
    return tostring(R.murmur3(table.concat(hashes), 0))
  end },
  { name = "rolls.seedFrom", run = function()
    local R = ns.Rolls
    return table.concat({
      R.seedFrom("Player-1-0000000A", 1795000000, 6291, "salt"),
      R.seedFrom(""), R.seedFrom(0), R.seedFrom(-1), R.seedFrom(9007199254740991),
      R.seedFrom(4294967296, -2147483648), R.seedFrom("\195\134lfric-T\195\171st", 6303, 1795003600, 12, 1),
    }, ",")
  end },
  { name = "rolls.stream", run = function()
    local R = ns.Rolls
    local out = {}
    local rng = R.newStream(2288071014)
    for i = 1, 3 do out[i] = exact(rng()) end
    -- L'Ecuyer's RngStreams stream g3, from its printed initial state.
    local g3 = R.newStream({ 1015873554, 1310354410, 2249465273, 994084013, 2912484720, 3876682925 })
    for i = 4, 8 do out[i] = exact(g3()) end
    return table.concat(out, ",")
  end },
  { name = "genetics.cross", run = function()
    local G, R = ns.Genetics, ns.Rolls
    local rng = R.newStream(R.seedFrom("selftest", "genetics"))
    local a = G.newGenome(DEFS, rng, { sex = "F" })
    local b = G.newGenome(DEFS, rng, { sex = "M" })
    local out = { G.serialize(DEFS, a), G.serialize(DEFS, b) }
    for _ = 1, 8 do out[#out + 1] = G.serialize(DEFS, (G.cross(DEFS, a, b, rng))) end
    local child = G.cross(DEFS, a, b, rng)
    local shown = G.express(DEFS, child)
    out[#out + 1] = G.hash(child)
    out[#out + 1] = exact(shown.size)
    return table.concat(out, ",")
  end },
  { name = "genetics.roundtrip", run = function()
    local G, R = ns.Genetics, ns.Rolls
    local rng = R.newStream(R.seedFrom("selftest", "roundtrip"))
    local out = {}
    for i = 1, 4 do
      local g = G.newGenome(DEFS, rng)
      local s = G.serialize(DEFS, g)
      local back = G.deserialize(DEFS, s)
      out[i] = (back and G.serialize(DEFS, back) == s and G.hash(back) == G.hash(g)) and s or ("lost:" .. s)
    end
    -- The golden string tests/test_genetics.lua checks against an independent implementation.
    out[#out + 1] = G.serialize(MENDEL, { fin = { "f", "F" }, hue = { "W", "W" } })
    return table.concat(out, ",")
  end },
  { name = "wire.codec", run = function()
    local Wire = ns.Wire
    local value = { 0, -1, 35, 36, -9007199254740992, 1795000000, 0.1, -2.5e-7, 1e300, 1 / 3, true, false,
      "a;b|c~d\0e\195\134", { k = "v", [7] = { 1, 2 } } }
    local s = Wire.Encode(value)
    local back = Wire.Decode(s)
    return s .. "|" .. tostring(back ~= nil and Wire.Encode(back) == s)
  end },
  { name = "wire.chunks", run = function()
    local Wire = ns.Wire
    local reg = Wire.newRegistry(WIRE_SCHEMAS)
    local payload = { s = allBytes():sub(1, 1024), i = { 0, 1, -1, 1795000000, 9007199254740992 },
      f = { 0.1, -2.5e-7, 1e300, 1 / 3 }, b = true }
    local parts = assert(Wire.Pack(reg, "selftest", payload, 1234))
    local rx, got = Wire.newReceiver(reg), nil
    for k = #parts, 1, -1 do got = rx:Receive("SelfTest", parts[k], 1) end -- out of order
    local whole = table.concat(parts, "\n")
    local same = got ~= nil and got.type == "selftest" and Wire.Encode(got.payload) == Wire.Encode(payload)
    return table.concat({ #parts, #whole, checksum(whole), tostring(same) }, ",")
  end },
  { name = "codec.aaq1", run = function() return ns.Codec.exportLine(AAQ1_G2) end },
  { name = "codec.aaq1.g3", run = function() return ns.Codec.exportLine(AAQ1_G3) end },
  -- docs/design/gdd.md:264: every client gets the same fish from the same facts. Without counters, so nothing is forced.
  -- slow only until the count of the login's set, which tests/test_evidence.lua pins, may change: it takes about 0.4 ms.
  -- As canonical JSON, which has every field the roll has, tells 54 from "54" and refuses a fraction.
  { name = "living.roll", slow = true, run = function() return ns.Codec.json(ns.CatchRoll.roll(ROLL_FACTS)) end },
}

-- What the headless Lua 5.1 computes for each check (tests/test_selftest.lua keeps it so). Outside
-- sources that agree: rolls.murmur3 is SMHasher's published 0xB0F57EE3; rolls.seedFrom and the first
-- three rolls.stream draws are tests/test_rolls.lua's reference vectors (an independent Python
-- implementation); the g3 draws are L'Ecuyer's published RngStreams outputs to 8 decimals; the last
-- genetics.roundtrip string is tests/test_genetics.lua's golden string; the two codec.aaq1 lines are
-- asap-plan.md Appendix B's, which its reference encoder and an independent Python codec agree on; living.roll is
-- tests/test_catchroll.lua's first golden roll, by an independent Python model of the roll.
SelfTest.EXPECTED = {
  ["rolls.murmur3"] = "2968878819",
  ["rolls.seedFrom"] = "2288071014,2147461709,2301947777,3482436383,2702656572,60677945,1163074478",
  ["rolls.stream"] = "80641251.52368869.0,120531266.66668059.0,124911513.24280755.0,97778928.22083086.0,"
    .. "129598931.14349039.0,133705570.44472834.0,123467871.48949048.-3,130613367.11354500.0",
  ["genetics.cross"] = "B1e2FABBCBAABrh,B1e2MBBABBBABld,B1e2MABABABBB09,B1e2MBBABBBABld,B1e2FBBACABBBnf,"
    .. "B1e2FABABBBBBfp,B1e2MBBACBBAA5e,B1e2MBBBCABBBax,B1e2MBBBBABABFs,B1e2MBBACABAAao,fdnBhLKO,83886080.0.1",
  ["genetics.roundtrip"] = "B1e2FABABBBABem,B1e2MBBBBBBAAkh,B1e2FAAAAABABpf,B1e2MABBBBBABR4,Bl7sABBBAW",
  ["wire.codec"] = "[I0I-1IzI10I-2gosa7pa2gwItop2v4Nzh4432wtsd.-1jN-1ahxt7o0ej1.-22Ngjxx0gghnr.qaN1n4iut4upn9."
    .. "-1iTFSa~3Bb~7Cc~7Ed~00e~C3~86;{I7[I1I2]Sk;Sv;}]|true",
  ["wire.chunks"] = "6,1394,1736250495,true",
  ["codec.aaq1"] = "!AAQ:1!eyJhZGRvbiI6InYwLjEuMC1iZXRhMSIsImNsb2NrT2Zmc2V0IjotMywicmVzaWRlbnRzIjpbeyJpdGVtIjo2MjkxLCJxIjox"
    .. "LCJzdHlsZSI6Im1pZHdhdGVyIn0seyJpdGVtIjo2MzU4LCJxIjoyLCJzdHlsZSI6ImRhcnRlciJ9XSwic2F2ZWRBdCI6MTc5NTAwMDEyMywic2Vx"
    .. "Ijo3LCJ0YW5rIjp7ImNhcGFjaXR5IjoxMn0sInYiOjF9!66d8390a",
  ["codec.aaq1.g3"] = "!AAQ:1!eyJhZGRvbiI6InFcIlxcXG5cdFx1MDAwMS/DqSIsImNsb2NrT2Zmc2V0IjotMjE0NzQ4MzY0OSwicmVzaWRlbnRzIjpb"
    .. "XSwic2F2ZWRBdCI6MjE0NzQ4MzY0OCwic2VxIjo0Mjk0OTY3Mjk2LCJ0YW5rIjp7IlplZCI6ZmFsc2UsIl94Ijp0cnVlLCJjYXBhY2l0eSI6MTJ9"
    .. "LCJ2IjoxfQ==!627c3033",
  ["living.roll"] = '{"bloated":false,"caught":6291,"grade":3,"hardy":true,"home":true,"item":6291,"lunker":false,'
    .. '"parts":[["Sound",2],["Hardy",1]],"q":1,"score":3,"temperament":"Placid","traits":"Bn9GACBCBBAAACABACACAAABACAAu7",'
    .. '"unknown":false,"w":54}',
}

local function clip(s)
  s = tostring(s)
  if #s > 280 then s = s:sub(1, 280) .. "..." end
  return s
end

-- Run(trigger, full) -> the result table it records: every check when full, else the quick set (the
-- slow ones are named in `skipped`). Never raises.
function SelfTest:Run(trigger, full)
  local started = Env.call("debugprofilestop")
  local result = { version = SelfTest.VERSION, trigger = trigger, mode = full and "full" or "quick",
    at = Env.call("time"), lua = _VERSION, passed = 0, failed = 0, checks = {} }
  for _, check in ipairs(SelfTest.CHECKS) do
    if check.slow and not full then
      result.skipped = result.skipped or {}
      result.skipped[#result.skipped + 1] = check.name
    else
      self:RunCheck(check, result)
    end
  end
  local stopped = Env.call("debugprofilestop")
  if type(started) == "number" and type(stopped) == "number" then result.ms = stopped - started end
  result.ok = result.failed == 0
  if ns.capture then ns.capture:SetMeta("selftest", result) end
  return result
end

-- One check against its expected value; an error in it fails that check only.
function SelfTest:RunCheck(check, result)
  local ok, got = pcall(check.run)
  local want = SelfTest.EXPECTED[check.name]
  local entry = { name = check.name, ok = ok and got == want }
  if not ok then
    entry.err = clip(got)
  elseif got ~= want then
    entry.got, entry.want = clip(got), clip(want)
  end
  result.checks[#result.checks + 1] = entry
  if entry.ok then result.passed = result.passed + 1 else result.failed = result.failed + 1 end
end

-- At login: the quick set, and it never raises.
function SelfTest:OnLogin()
  -- Remember both results for Export. A manual self-test replaces capture.meta.selftest.
  local ok, result = pcall(self.Run, self, "login", false)
  if not ok then
    if ns.Probe then ns.Probe.RecordError("SelfTest:Run", result) end
    return
  end
  local g2, g3
  for _, check in ipairs(result.checks) do
    if check.name == "codec.aaq1" then g2 = check.ok end
    if check.name == "codec.aaq1.g3" then g3 = check.ok end
  end
  self.exportOK = g2 and g3
end
