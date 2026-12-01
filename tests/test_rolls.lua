-- Sim/Rolls.lua: the deterministic, verifiable roll library (docs/design/brief.md#decided-brief-2026-12-01).
-- Evidence tier: stub-verified. Rolls is pure Lua 5.1 arithmetic, so these runs exercise the same code
-- the client runs; nothing here is client-verified.
--
-- Vector provenance. "published" vectors come from the cited primary source. "reference" vectors come
-- from an independent Python big-integer implementation written from those same published sources
-- (not translated from the Lua); its text and the cross-check runs are in the slice report.
local T = ...
local W = dofile("tests/stubs/wow_env.lua")
local env = W.new()
local ns = W.loadAddon(env)
local R = ns.Rolls

local floor, HUGE = math.floor, math.huge

-- The shared T.near passes NaN (math.abs(NaN - x) > eps is false), so every closeness check in this
-- file goes through near(), which rejects NaN first.
local function near(actual, expected, eps, msg)
  if actual ~= actual then error((msg or "near") .. ": got NaN", 2) end
  T.near(actual, expected, eps, msg)
end

-- 4 bytes little-endian, as SMHasher stores each hash in its verification buffer.
local function le32(h)
  return string.char(h % 256, floor(h / 256) % 256, floor(h / 65536) % 256, floor(h / 16777216) % 256)
end

-- Statistics. Every test uses fixed seeds, so a pass is a fixed fact, not luck; the bounds say how
-- unlikely a pass would be for a broken generator.
local function chiSquare(counts, expected) -- expected: a number, or an array matching counts
  local x2 = 0
  for i = 1, #counts do
    local e = type(expected) == "table" and expected[i] or expected
    x2 = x2 + (counts[i] - e) ^ 2 / e
  end
  return x2
end
-- Chi-square critical values at alpha = 0.001, by degrees of freedom (computed from the regularised
-- incomplete gamma function; they agree with standard tables, e.g. 99 -> 148.23).
local CHI2 = { [2] = 13.82, [3] = 16.27, [5] = 20.52, [9] = 27.88, [19] = 43.82, [99] = 148.23 }

local function correlation(xs, ys)
  local n, sx, sy = #xs, 0, 0
  for i = 1, n do sx, sy = sx + xs[i], sy + ys[i] end
  local mx, my = sx / n, sy / n
  local sxy, sxx, syy = 0, 0, 0
  for i = 1, n do
    local dx, dy = xs[i] - mx, ys[i] - my
    sxy, sxx, syy = sxy + dx * dy, sxx + dx * dx, syy + dy * dy
  end
  return sxy / math.sqrt(sxx * syy)
end

-- A scripted rng (randomness is the system boundary we fake): returns the given draws in order.
local function script(...)
  local vals, i = { ... }, 0
  return function()
    i = i + 1
    return assert(vals[i], "script ran out of draws")
  end
end

-- Wraps an rng and counts the draws taken from it.
local function counting(rng)
  local c = { n = 0 }
  c.rng = function() c.n = c.n + 1 return rng() end
  return c
end

local BELOW_ONE = 1 - 2 ^ -53 -- the largest double below 1

-- Draws that should be independent uniforms: 20-bin chi-square and lag-1 correlation.
local function assertIndependentUniform(us, what)
  local counts, prev, nxt = {}, {}, {}
  for i = 1, 20 do counts[i] = 0 end
  for i, u in ipairs(us) do
    local b = floor(u * 20) + 1
    counts[b] = counts[b] + 1
    if i > 1 then prev[#prev + 1], nxt[#nxt + 1] = us[i - 1], u end
  end
  T.truthy(chiSquare(counts, #us / 20) < CHI2[19], what .. ": not uniform")
  T.truthy(math.abs(correlation(prev, nxt)) < 4 / math.sqrt(#us), what .. ": lag-1 correlated")
end

T.describe("Rolls hash", function()
  T.it("matches SMHasher's published verification value for MurmurHash3_x86_32", function()
    -- Published: 0xB0F57EE3, SMHasher src/main.cpp row "Murmur3A"
    -- (https://github.com/aappleby/smhasher/blob/master/src/main.cpp). Procedure from
    -- src/KeysetTest.cpp VerificationTest: key[i] = i; hash the first i bytes with seed 256 - i;
    -- then hash the 256 results (4 bytes little-endian each) with seed 0. Covers every tail length.
    local key, hashes = {}, {}
    for i = 0, 255 do
      hashes[#hashes + 1] = le32(R.murmur3(table.concat(key), 256 - i))
      key[#key + 1] = string.char(i)
    end
    T.eq(R.murmur3(table.concat(hashes), 0), 0xB0F57EE3)
  end)
end)

T.describe("Rolls.seedFrom", function()
  T.it("encodes each input as a tagged, length-prefixed byte string", function()
    -- By hand from the spec: "s" + uint32 LE length + bytes; "i" + int64 LE two's complement.
    T.eq(R.encode("ab", 1, -1), "s\2\0\0\0ab" .. "i\1\0\0\0\0\0\0\0" .. "i\255\255\255\255\255\255\255\255")
    T.eq(R.encode(2 ^ 40 + 5), "i\5\0\0\0\0\1\0\0")
    T.eq(R.encode(-2 ^ 31), "i\0\0\0\128\255\255\255\255")
  end)

  T.it("hashes the encoding with MurmurHash3 (reference vectors)", function()
    local cases = {
      { { "Player-1-0000000A", 1795000000, 6291, "salt" }, 2288071014 },
      { { "" }, 2147461709 },
      { { 0 }, 2301947777 },
      { { -1 }, 3482436383 },
      { { 9007199254740991 }, 2702656572 },
      { { -9007199254740991 }, 2405981559 },
      { { 4294967296, -2147483648 }, 60677945 },
      { { "\195\134lfric-T\195\171st", 6303, 1795003600, 12, 1 }, 1163074478 }, -- UTF-8 bytes
      { { "ab", "c" }, 818088938 },
      { { "a", "bc" }, 3415241468 },
    }
    for _, c in ipairs(cases) do T.eq(R.seedFrom(unpack(c[1])), c[2]) end
    -- If a vector in this file has to change, the algorithm changed: bump Rolls.VERSION with it.
    T.eq(R.VERSION, 1)
  end)

  T.it("treats argument boundaries, types and order as part of the input", function()
    T.truthy(R.seedFrom(1) ~= R.seedFrom("1"))
    T.truthy(R.seedFrom(1, 2) ~= R.seedFrom(2, 1))
    T.truthy(R.seedFrom("ab", "") ~= R.seedFrom("a", "b"))
  end)

  T.it("rejects inputs another client could not reproduce", function()
    local bad = {
      function() return R.seedFrom() end,
      function() return R.seedFrom(nil) end,
      function() return R.seedFrom("a", nil, 1) end,
      function() return R.seedFrom(true) end,
      function() return R.seedFrom({}) end,
      function() return R.seedFrom(1.5) end,
      function() return R.seedFrom(0 / 0) end,
      function() return R.seedFrom(1 / 0) end,
      function() return R.seedFrom(2 ^ 53) end,
      function() return R.seedFrom(-2 ^ 53) end,
    }
    for i, fn in ipairs(bad) do T.raises(fn, "seed input", "case " .. i) end
  end)
end)

local M1, M2 = 4294967087, 4294944443 -- MRG32k3a's moduli

T.describe("Rolls.newStream", function()
  T.it("reproduces L'Ecuyer's published MRG32k3a outputs", function()
    -- Published (8 decimals): RngStreams test output,
    -- https://www.iro.umontreal.ca/~lecuyer/myftp/streams00/c/test2RngStream.res
    -- Stream g3, from its printed initial state: its first 5 outputs.
    local g3 = R.newStream({ 1015873554, 1310354410, 2249465273, 994084013, 2912484720, 3876682925 })
    for _, want in ipairs({ 0.72850979, 0.96558728, 0.99618413, 0.11498842, 0.97314542 }) do
      near(g3(), want, 5e-9)
    end
    -- Stream g1, from the package seed {12345 x 6}: its 36th output.
    local g1 = R.newStream({ 12345, 12345, 12345, 12345, 12345, 12345 })
    for _ = 1, 35 do g1() end
    near(g1(), 0.07941674, 5e-9)
  end)

  T.it("expands a 32-bit seed exactly as the reference does, at the reduction edges too", function()
    local cases = { -- reference vectors; the comment names the expansion word each seed pins
      { 0, { 0.7396056516650077, 0.16548532210778144, 0.03124464594267457 } },
      { 2288071014, { 0.6008241458263767, 0.8980279191839061, 0.9306632977859038 } }, -- seedFrom(catch) above
      { 2498111178, { 0.496377185975773, 0.9664659244066367, 0.03141152498628879 } }, -- w1 = 2^32-1: x0 = 210
      { 2693813917, { 0.49599359444497804, 0.9066942251735365, 0.30055413849541474 } }, -- w1 = m1-2: x0 = m1-1
      { 2425768179, { 0.5961222550816436, 0.8891713686631166, 0.8791827601078 } }, -- w2 = m1-1: x1 = 1
      { 3124738463, { 0.08494639342391162, 0.9115760246309949, 0.7249151602812004 } }, -- w4 = 2^32-1: y0 = 22854
      { 2077292491, { 0.9969058009694347, 0.4478799195864758, 0.8782893178714855 } }, -- w6 = m2-2: y2 = m2-1
    }
    for _, c in ipairs(cases) do
      local rng = R.newStream(c[1])
      for i, want in ipairs(c[2]) do T.eq(rng(), want, "seed " .. c[1] .. " draw " .. i) end
    end
  end)

  T.it("steps raw states at the edges of each modulus exactly (reference vectors)", function()
    local cases = {
      { { 0, 0, 1, 0, 0, 1 }, { 0.9998771555196607, 0.18589024284509256, 0.235718241201107 } },
      { { M1 - 1, M1 - 1, M1 - 1, M2 - 1, M2 - 1, M2 - 1 }, { 0.9996656947607325, 0.44412455600171996, 0.985800611331716 } },
      -- The first step gives p1 == p2 (= a12; y2 = a12 / a21 mod m2), so it returns m1 * norm.
      { { 0, 1, 0, 0, 0, 1226359468 }, { 0.9999999997671695, 0.5771754577412492, 0.7302443554836386 } },
    }
    for n, c in ipairs(cases) do
      local rng = R.newStream(c[1])
      for i, want in ipairs(c[2]) do T.eq(rng(), want, "state " .. n .. " draw " .. i) end
    end
  end)

  T.it("draws stay strictly inside (0, 1) and repeat for the same seed", function()
    local a, b = R.newStream(7), R.newStream(7)
    for _ = 1, 20000 do
      local x = a()
      T.eq(x, b())
      T.truthy(x > 0 and x < 1, "out of range: " .. x)
    end
  end)

  T.it("rejects seeds and states MRG32k3a cannot use", function()
    local bad = { -1, 2 ^ 32, 1.5, "7", { 0, 0, 0, 1, 1, 1 }, { 1, 1, 1, 0, 0, 0 }, { M1, 1, 1, 1, 1, 1 },
      { 1, 1, 1, M2, 1, 1 }, { 1, 2, 3, 4, 5 }, { 1, 1, 1, 1, 1, 1, 1 }, { 1, 1, 1, 1, 1, 1.5 } }
    for i, s in ipairs(bad) do T.raises(function() return R.newStream(s) end, "Rolls.newStream", "case " .. i) end
  end)
end)

T.describe("Rolls stream statistics", function()
  T.it("100k draws are uniform: 100-bin chi-square, mean 1/2, variance 1/12", function()
    local rng, N = R.newStream(R.seedFrom("uniformity", 1)), 100000
    local counts, sum, sumSq = {}, 0, 0
    for i = 1, 100 do counts[i] = 0 end
    for _ = 1, N do
      local u = rng()
      local b = floor(u * 100) + 1
      counts[b] = counts[b] + 1
      sum, sumSq = sum + u, sumSq + u * u
    end
    local mean = sum / N
    T.truthy(chiSquare(counts, N / 100) < CHI2[99], "chi-square")
    near(mean, 0.5, 4 * math.sqrt(1 / 12 / N), "mean")
    -- sd of a sample variance of U(0,1): sqrt((1/80 - 1/144) / N)
    near(sumSq / N - mean * mean, 1 / 12, 4 * math.sqrt((1 / 80 - 1 / 144) / N), "variance")
  end)

  T.it("consecutive integer seeds give unrelated streams", function()
    local first = {}
    for s = 1, 4000 do first[s] = R.newStream(s)() end
    assertIndependentUniform(first, "first draws of seeds 1..4000")
  end)

  T.it("the rolls of consecutive catches are unrelated", function()
    local first = {}
    for n = 1, 4000 do first[n] = R.newStream(R.seedFrom("Player-1-0000000A", 1795000000, 6291, n, 1))() end
    assertIndependentUniform(first, "first draws of catches 1..4000")
  end)

  T.it("changing any one public input flips each seed bit half the time (avalanche)", function()
    local flips, cases, total = {}, 0, 0
    for b = 1, 32 do flips[b] = 0 end
    local function record(a, b)
      cases = cases + 1
      for bit = 1, 32 do
        local p, q = a % 2, b % 2
        if p ~= q then flips[bit], total = flips[bit] + 1, total + 1 end
        a, b = (a - p) / 2, (b - q) / 2
      end
    end
    for n = 1, 1000 do
      local base = R.seedFrom("Player-1-0000000A", 1795000000 + n, 6291, n, 1)
      record(base, R.seedFrom("Player-1-0000000A", 1795000000 + n, 6291, n + 1, 1)) -- catch number
      record(base, R.seedFrom("Player-1-0000000A", 1795000000 + n, 6292, n, 1)) -- item
      record(base, R.seedFrom("Player-1-0000000A", 1795000000 + n, 6291, n, 2)) -- slot, the last input
      record(base, R.seedFrom("Player-1-0000000B", 1795000000 + n, 6291, n, 1)) -- player
    end
    near(total / cases, 16, 4 * math.sqrt(8 / cases), "mean bits flipped")
    for bit = 1, 32 do near(flips[bit] / cases, 0.5, 4 * math.sqrt(0.25 / cases), "bit " .. bit) end
  end)
end)

T.describe("Rolls.pick", function()
  T.it("maps one draw onto the running sum of the weights", function()
    -- weights 1, 3, 0, 4 (total 8): x = u * 8 falls in [0,1) -> 1, [1,4) -> 2, [4,8) -> 4
    local rng = script(0, 0.124, 0.125, 0.499, 0.5, 0.99)
    for _, want in ipairs({ 1, 1, 2, 2, 4, 4 }) do T.eq(R.pick(rng, { 1, 3, 0, 4 }), want) end
    local entries = { { id = "a", w = 1 }, { id = "b", w = 3 } }
    local i, e = R.pick(script(0.3), entries, "w")
    T.eq(i, 2)
    T.eq(e.id, "b")
  end)

  T.it("never returns a zero-weight entry, at either end or between", function()
    T.eq(R.pick(script(0), { 0, 0, 5, 0 }), 3)
    T.eq(R.pick(script(BELOW_ONE), { 0, 5, 0, 0 }), 2)
    T.eq(R.pick(script(0.5), { 1, 0, 0, 1 }), 4) -- x = 1 lands exactly on the zero-weight run
  end)

  T.it("follows the weights over 50k draws", function()
    local rng, counts, N = R.newStream(R.seedFrom("pick", 1)), { 0, 0, 0, 0 }, 50000
    for _ = 1, N do
      local i = R.pick(rng, { 1, 2, 3, 4 })
      counts[i] = counts[i] + 1
    end
    T.truthy(chiSquare(counts, { N * 0.1, N * 0.2, N * 0.3, N * 0.4 }) < CHI2[3], "chi-square")
  end)

  T.it("takes exactly one draw, and returns nil when every weight is zero", function()
    local c = counting(R.newStream(1))
    R.pick(c.rng, { 2, 5, 1 })
    T.eq(c.n, 1)
    T.eq(R.pick(c.rng, { 0, 0 }), nil)
    T.eq(c.n, 2)
  end)

  T.it("lands on the last real weight when rounding reaches the total", function()
    -- Subnormal weights: 0.9 * 1e-323 rounds up to 1e-323, the total itself (Codex review, pass 1).
    T.eq(R.pick(script(0.9), { 5e-324, 5e-324, 0 }), 2)
    local pool = { { id = "a", weight = 5e-324 }, { id = "b", weight = 5e-324 }, { id = "zero", weight = 0 } }
    T.deepEq(R.sample(script(0.9), pool, 1), { "b" })
  end)

  T.it("rejects weights whose total overflows", function()
    T.raises(function() R.pick(script(0.5), { 1e308, 1e308 }) end, "finite total")
    T.raises(function() R.sample(script(0.5), { { id = "a", weight = 1e308 }, { id = "b", weight = 1e308 } }, 1) end,
      "finite total")
  end)

  T.it("rejects bad weights and an rng that leaves [0, 1)", function()
    T.raises(function() R.pick(script(0.5), { 1, -1 }) end, "weight")
    T.raises(function() R.pick(script(0.5), { 1, 0 / 0 }) end, "weight")
    T.raises(function() R.pick(script(0.5), { 1, 1 / 0 }) end, "weight")
    T.raises(function() R.pick(script(0.5), { { w = 1 }, {} }, "w") end, "weight")
    T.raises(function() R.pick(script(1), { 1, 1 }) end, "rng")
    T.raises(function() R.pick(script(0 / 0), { 1, 1 }) end, "rng")
  end)
end)

T.describe("Rolls.chance", function()
  T.it("succeeds exactly when the draw falls below p", function()
    local rng = script(0.2499, 0.25, 0, BELOW_ONE)
    T.eq(R.chance(rng, 0.25), true)
    T.eq(R.chance(rng, 0.25), false)
    T.eq(R.chance(rng, 0), false) -- p = 0 never succeeds, even on a draw of 0
    T.eq(R.chance(rng, 1), true) -- p = 1 always succeeds
  end)

  T.it("succeeds at rate p over 50k trials", function()
    local rng, hits, N = R.newStream(R.seedFrom("chance", 1)), 0, 50000
    for _ = 1, N do if R.chance(rng, 0.3) then hits = hits + 1 end end
    near(hits, N * 0.3, 4 * math.sqrt(N * 0.3 * 0.7))
  end)

  T.it("takes exactly one draw, even when p is 0 or 1", function()
    local c = counting(R.newStream(2))
    R.chance(c.rng, 0)
    R.chance(c.rng, 1)
    R.chance(c.rng, 0.5)
    T.eq(c.n, 3)
  end)

  T.it("rejects p outside [0, 1]", function()
    for _, p in ipairs({ -0.1, 1.1, 0 / 0, "0.5" }) do
      T.raises(function() R.chance(script(0.5), p) end, "probability")
    end
  end)
end)

T.describe("Rolls.skewed and Rolls.percentile", function()
  T.it("maps one draw through u^k above the lifted floor", function()
    T.eq(R.skewed(script(0.5), 10, 20, 2), 12.5) -- 10 + 10 * 0.5^2
    T.eq(R.skewed(script(0.5), 10, 20, 2, 0.2), 14) -- floor 12, then 12 + 8 * 0.5^2
    T.eq(R.skewed(script(0), 10, 20, 2, 0.2), 12) -- the lowest roll is the floor
    T.eq(R.skewed(script(0.5), 10, 20, 1), 15) -- k = 1 is uniform
    T.eq(R.skewed(script(0.25), 0, 1, 0.5), 0.5) -- k < 1 skews high
  end)

  T.it("moves the mean to floor + (hi - floor) / (k + 1)", function()
    local function check(lo, hi, k, lift, label)
      local rng, N, sum = R.newStream(R.seedFrom("skew", label)), 50000, 0
      for _ = 1, N do sum = sum + R.skewed(rng, lo, hi, k, lift) end
      local f = lo + (hi - lo) * lift
      local mean = f + (hi - f) / (k + 1)
      local sd = (hi - f) * math.sqrt(1 / (2 * k + 1) - 1 / (k + 1) ^ 2) -- sd of u^k, scaled
      near(sum / N, mean, 4 * sd / math.sqrt(N), label)
    end
    check(0, 1, 2.2, 0, "k 2.2") -- The Fishing Log's exponent (fishing-log-addon.md A2): mean 0.3125
    check(0, 1, 0.5, 0, "k 0.5") -- skewed high: mean 2/3
    check(2, 10, 2.2, 0.17, "k 2.2 lift .17")
  end)

  T.it("the floor raises the minimum but never the maximum", function()
    local a, b = R.newStream(R.seedFrom("floor", 1)), R.newStream(R.seedFrom("floor", 1))
    local f = 2 + 8 * 0.17
    local min0, max0, minL, maxL = HUGE, -HUGE, HUGE, -HUGE
    for _ = 1, 50000 do
      local w0, wL = R.skewed(a, 2, 10, 2.2), R.skewed(b, 2, 10, 2.2, 0.17) -- same draw for both
      T.truthy(wL >= w0 and wL >= f and wL <= 10, "lifted roll out of order")
      min0, max0 = math.min(min0, w0), math.max(max0, w0)
      minL, maxL = math.min(minL, wL), math.max(maxL, wL)
    end
    T.truthy(min0 < f, "without the floor, rolls fall below it")
    near(minL, f, 0.01, "with it, the lowest roll sits on the floor")
    near(maxL, max0, 0.001, "the highest roll is not raised")
    near(maxL, 10, 0.01, "and still reaches the top of the range")
    T.truthy(R.skewed(script(BELOW_ONE), 2, 10, 2.2, 0.17) <= 10)
  end)

  T.it("percentile undoes the skew and places the floor", function()
    for _, u in ipairs({ 0.1, 0.5, 0.9 }) do
      near(R.percentile(R.skewed(script(u), 2, 10, 2.2), 2, 10, 2.2), u, 1e-12)
    end
    -- "Lift 0.17 sets the lowest percentile at 0.45" (docs/research/fishing-log-addon.md, A2)
    near(R.percentile(2 + 8 * 0.17, 2, 10, 2.2), 0.45, 0.005)
    T.eq(R.percentile(2, 2, 10, 2.2), 0)
    T.eq(R.percentile(10, 2, 10, 2.2), 1)
    T.eq(R.percentile(12, 2, 10, 2.2), 1) -- clamped: e.g. an oversized catch above the range
    T.eq(R.percentile(1, 2, 10, 2.2), 0)
  end)

  T.it("takes exactly one draw, even for an empty range", function()
    local c = counting(R.newStream(3))
    R.skewed(c.rng, 2, 10, 2.2, 0.3)
    R.skewed(c.rng, 5, 5, 2)
    T.eq(c.n, 2)
  end)

  T.it("rejects bad ranges, exponents and floors", function()
    local bad = {
      function() R.skewed(script(0.5), 10, 2, 2) end,
      function() R.skewed(script(0.5), 0, 1 / 0, 2) end,
      function() R.skewed(script(0.5), 0, 1, 0) end,
      function() R.skewed(script(0.5), 0, 1, 1 / 0) end,
      function() R.skewed(script(0.5), 0, 1, 0 / 0) end,
      function() R.skewed(script(0.5), 0, 1, 2, -0.1) end,
      function() R.skewed(script(0.5), 0, 1, 2, 1.1) end,
      function() R.percentile(5, 2, 2, 2) end,
      function() R.percentile(5, 2, 10, -1) end,
      function() R.percentile(0 / 0, 2, 10, 2) end,
      function() R.skewed(script(0.5), -1e308, 1e308, 1) end, -- hi - lo overflows (Codex review, pass 2)
      function() R.percentile(0, -1e308, 1e308, 1) end,
    }
    for i, fn in ipairs(bad) do T.raises(fn, "Rolls%.", "case " .. i) end
  end)
end)

local function constant(u) return function() return u end end

T.describe("Rolls.pity", function()
  local P = R.pity

  T.it("the Nth attempt after the last hit always hits (cap)", function()
    local cfg, counters, rng = { base = 0, cap = 5 }, {}, constant(BELOW_ONE)
    for round = 1, 2 do
      for miss = 1, 4 do
        T.eq(P.trial(rng, cfg, counters, "prize"), false, "round " .. round .. " attempt " .. miss)
        T.eq(counters.prize, miss)
      end
      local hit, byPity = P.trial(rng, cfg, counters, "prize")
      T.eq(hit, true, "round " .. round .. " attempt 5")
      T.eq(byPity, true)
      T.eq(counters.prize, 0)
    end
    T.eq(P.trial(rng, { base = 0, cap = 1 }, counters, "every"), true) -- cap 1: every attempt hits
  end)

  T.it("linear and multiplicative ramps raise the chance after each miss", function()
    local lin = { base = 0.1, ramp = "linear", step = 0.05 }
    near(P.chance(lin, 0), 0.1, 1e-15)
    near(P.chance(lin, 2), 0.2, 1e-15)
    T.eq(P.chance(lin, 18), 1) -- 0.1 + 18 * 0.05 reaches 1
    T.eq(P.chance(lin, 30), 1) -- and stays there
    local mul = { base = 0.01, ramp = "multiplicative", step = 2 }
    near(P.chance(mul, 3), 0.08, 1e-15)
    T.eq(P.chance(mul, 7), 1) -- 1.28, held at 1
    local flat = { base = 0.02, cap = 60 } -- the draft Legend trail, band 1 (docs/design/gdd.md K40)
    T.eq(P.chance(flat, 58), 0.02)
    T.eq(P.chance(flat, 59), 1)
  end)

  T.it("a multiplicative ramp is base * step^m by binary exponentiation (reference vectors)", function()
    -- These bits differ from both m sequential multiplications and pow (reference script).
    local mul = { base = 0.001, ramp = "multiplicative", step = 1.2 }
    T.eq(P.chance(mul, 7), 0.0035831808)
    T.eq(P.chance(mul, 9), 0.0051597803519999996)
    T.eq(P.chance({ base = 0, ramp = "multiplicative", step = 2 }, 5000), 0) -- 0 * 2^5000 is 0, not NaN
  end)

  T.it("a multiplicative ramp costs O(log m), however far out", function()
    local t0 = os.clock()
    T.eq(P.chance({ base = 0.5, ramp = "multiplicative", step = 1 }, 2 ^ 24), 0.5)
    T.eq(P.chance({ base = 0.5, ramp = "multiplicative", step = 1 }, 2 ^ 52 - 1), 0.5)
    T.eq(P.chance({ base = 1e-300, ramp = "multiplicative", step = 1 + 2 ^ -52 }, 2 ^ 52 - 1) < 1e-299, true)
    local dt = os.clock() - t0
    T.truthy(dt < 0.05, ("took %.3f s"):format(dt))
  end)

  T.it("reports when pity, not the base chance, made the hit", function()
    local cfg = { base = 0.1, ramp = "linear", step = 0.05 }
    local counters = { k = 2 } -- two misses: chance 0.2
    local hit, byPity = P.trial(script(0.15), cfg, counters, "k")
    T.eq(hit, true)
    T.eq(byPity, true)
    counters.k = 2
    hit, byPity = P.trial(script(0.05), cfg, counters, "k")
    T.eq(hit, true)
    T.eq(byPity, false)
    counters.k = 2
    hit, byPity = P.trial(script(0.25), cfg, counters, "k")
    T.eq(hit, false)
    T.eq(byPity, false)
    T.eq(counters.k, 3)
  end)

  T.it("partial credit counts toward the cap in whole units (a get-away worth half a miss)", function()
    -- docs/design/gdd.md K15 (DEFAULT): "A get-away counts 1/2". units = 2 per miss, 1 per get-away.
    local cfg, counters, rng = { base = 0, cap = 30, units = 2 }, {}, constant(BELOW_ONE)
    for _ = 1, 28 do P.trial(rng, cfg, counters, "prize") end
    T.eq(counters.prize, 56)
    T.eq(P.chance(cfg, 57), 0) -- 28.5 misses: not yet
    P.credit(counters, "prize", 1)
    P.credit(counters, "prize", 1)
    T.eq(counters.prize, 58) -- 29 misses' worth
    local hit, byPity = P.trial(rng, cfg, counters, "prize")
    T.eq(hit, true)
    T.eq(byPity, true)
    T.eq(P.credit({ k = 3 }, "k", 4), 7)
    local big, bc = { base = 0, cap = 3, units = 2 ^ 20 }, {} -- the largest unit size still counts exactly
    T.eq(P.trial(rng, big, bc, "b"), false)
    T.eq(P.trial(rng, big, bc, "b"), false)
    T.eq(P.trial(rng, big, bc, "b"), true)
    -- a ramp counts whole misses only: 3 units at 2 per miss is 1 miss, so 0.1 + 0.1
    near(P.chance({ base = 0.1, ramp = "linear", step = 0.1, units = 2 }, 3), 0.2, 1e-15)
  end)

  T.it("keeps its state as plain integers in the caller's table, so a reload changes nothing", function()
    local cfg = { base = 0.05, ramp = "linear", step = 0.02, cap = 40 }
    local a, b = R.newStream(R.seedFrom("pity reload", 1)), R.newStream(R.seedFrom("pity reload", 1))
    local live, saved = {}, {}
    for _ = 1, 200 do P.trial(a, cfg, live, "x") ; P.trial(b, cfg, saved, "x") end
    local reloaded = { x = saved.x } -- what SavedVariables hands back: the same integer
    T.eq(math.floor(reloaded.x), reloaded.x)
    for _ = 1, 200 do
      T.eq(P.trial(a, cfg, live, "x"), P.trial(b, cfg, reloaded, "x"))
      T.eq(live.x, reloaded.x)
    end
  end)

  T.it("holds a counter at 2^53 - 1 instead of overflowing, and a certain hit still comes", function()
    local miss, top = constant(BELOW_ONE), 2 ^ 53 - 1
    local c = {}
    T.eq(P.credit(c, "k", 2 ^ 53 - 2), 2 ^ 53 - 2)
    local hit, byPity = P.trial(miss, { base = 0, cap = 3, units = 2 }, c, "k") -- far past the cap
    T.eq(hit, true)
    T.eq(byPity, true)
    T.eq(c.k, 0)
    c.k = 2 ^ 53 - 2
    P.trial(miss, { base = 0 }, c, "k")
    T.eq(c.k, top)
    P.trial(miss, { base = 0 }, c, "k") -- one more miss holds there
    T.eq(c.k, top)
    T.eq(P.credit({ k = top }, "k", 2), top)
  end)

  T.it("takes exactly one draw, even when the hit is certain or impossible", function()
    local c = counting(R.newStream(4))
    P.trial(c.rng, { base = 0, cap = 1 }, {}, "certain")
    P.trial(c.rng, { base = 0 }, {}, "impossible")
    P.trial(c.rng, { base = 0.5, ramp = "multiplicative", step = 3 }, { m = 4 }, "m")
    T.eq(c.n, 3)
  end)

  T.it("rejects bad configurations, counters and credits", function()
    local bad = {
      function() P.chance({ base = 1.5 }, 0) end,
      function() P.chance({ base = 0.1, ramp = "liner", step = 2 }, 0) end,
      function() P.chance({ base = 0.1, ramp = "linear", step = -0.1 }, 0) end,
      function() P.chance({ base = 0.1, ramp = "linear" }, 0) end,
      function() P.chance({ base = 0.1, ramp = "multiplicative", step = 0.5 }, 0) end,
      function() P.chance({ base = 0.1, step = 0.1 }, 0) end, -- a step without a ramp
      function() P.chance({ base = 0.1, cap = 0 }, 0) end,
      function() P.chance({ base = 0.1, cap = 2.5 }, 0) end,
      function() P.chance({ base = 0.1, units = 0 }, 0) end,
      function() P.chance({ base = 0.1 }, -1) end,
      function() P.chance({ base = 0.1 }, 1.5) end,
      function() P.trial(script(0.5), { base = 0.1 }, { k = "3" }, "k") end,
      function() P.credit({}, "k", -1) end,
      function() P.credit({}, "k", 0.5) end,
      -- No configuration may need a counter of 2^53 or more (Codex review, pass 2): units are capped
      -- at 2^20, and the cap's threshold (cap - 1) * units must stay below 2^53.
      function() P.chance({ base = 0, cap = 3, units = 2 ^ 52 }, 0) end,
      function() P.chance({ base = 0.1, units = 2 ^ 20 + 1 }, 0) end,
      function() P.chance({ base = 0, cap = 2 ^ 40, units = 2 ^ 20 }, 0) end,
    }
    for i, fn in ipairs(bad) do T.raises(fn, "Rolls%.pity", "case " .. i) end
  end)
end)

T.describe("Rolls.pity balancing", function()
  local P = R.pity

  T.it("expected tries and P(hit by n) match closed forms", function()
    local flat = { base = 0.25 } -- geometric: E = 1/p
    near(P.expectedTries(flat), 4, 1e-12)
    near(P.hitBy(flat, 3), 0.578125, 1e-15) -- 1 - 0.75^3
    T.eq(P.hitBy(flat, 0), 0)
    local capped = { base = 0.25, cap = 3 } -- E = 1 + 0.75 + 0.75^2
    near(P.expectedTries(capped), 2.3125, 1e-12)
    near(P.hitBy(capped, 2), 0.4375, 1e-15)
    T.eq(P.hitBy(capped, 3), 1)
    near(P.expectedTries({ base = 0.5, ramp = "linear", step = 0.5 }), 1.5, 1e-12) -- chances .5, 1
    near(P.expectedTries({ base = 0.25, ramp = "multiplicative", step = 2 }), 2.125, 1e-12) -- .25, .5, 1
    T.eq(P.expectedTries({ base = 0, cap = 1 }), 1)
    -- The draft Legend trail, band 1 (gdd.md K40): 2 %, guaranteed by the 60th: (1 - 0.98^60) / 0.02
    local legend = { base = 0.02, cap = 60 }
    near(P.expectedTries(legend), 35.12234286539398, 1e-9)
    near(P.hitBy(legend, 59), 1 - 0.98 ^ 59, 1e-12)
    T.eq(P.hitBy(legend, 60), 1)
  end)

  T.it("a zero chance with no cap never hits", function()
    T.eq(P.expectedTries({ base = 0 }), HUGE)
    T.eq(P.expectedTries({ base = 0, ramp = "multiplicative", step = 2 }), HUGE)
    T.eq(P.hitBy({ base = 0 }, 1000), 0)
  end)

  T.it("exact math agrees with a Monte Carlo of pity.trial", function()
    local configs = {
      { base = 0.08, cap = 30 }, -- like the draft "Prize or better within 30 catches" (gdd.md K15)
      { base = 0.01, ramp = "linear", step = 0.01, cap = 50 },
      { base = 0.005, ramp = "multiplicative", step = 1.5 },
    }
    for ci, cfg in ipairs(configs) do
      local exact = P.expectedTries(cfg)
      -- moments from the pmf P(T = t) = hitBy(t) - hitBy(t - 1), a second route to the mean
      local mean, second, t, prev = 0, 0, 0, 0
      repeat
        t = t + 1
        local cur = P.hitBy(cfg, t)
        mean, second, prev = mean + t * (cur - prev), second + t * t * (cur - prev), cur
      until cur == 1
      near(mean, exact, 1e-9, "config " .. ci .. ": pmf mean")
      local sd, q = math.sqrt(second - mean * mean), floor(exact)
      local rng, counters, N, runs, attempts, sum, within = R.newStream(R.seedFrom("pity mc", ci)), {}, 5000, 0, 0, 0, 0
      while runs < N do
        attempts = attempts + 1
        if P.trial(rng, cfg, counters, "k") then
          runs, sum = runs + 1, sum + attempts
          if attempts <= q then within = within + 1 end
          attempts = 0
        end
      end
      near(sum / N, exact, 4 * sd / math.sqrt(N), "config " .. ci .. ": simulated mean")
      local pq = P.hitBy(cfg, q)
      near(within / N, pq, 4 * math.sqrt(pq * (1 - pq) / N), "config " .. ci .. ": P(hit by " .. q .. ")")
    end
  end)

  T.it("see exactly the chances pity.chance reports", function()
    local configs = { { base = 0.01, ramp = "multiplicative", step = 1.7, cap = 40 },
      { base = 0.003, ramp = "multiplicative", step = 2.5 }, { base = 0.02, ramp = "linear", step = 0.013, cap = 50 },
      { base = 0.05, cap = 30, units = 2 },
      { base = 0.001, ramp = "multiplicative", step = 1.2 } } -- pow would differ at attempt 20 (Codex, pass 2)
    for ci, cfg in ipairs(configs) do
      local s = 1 -- P(no hit in the first n attempts), from pity.chance
      for n = 0, 45 do
        T.eq(P.hitBy(cfg, n), 1 - s, "config " .. ci .. ", n = " .. n)
        s = s * (1 - P.chance(cfg, n * (cfg.units or 1)))
      end
    end
  end)

  T.it("run in linear time, even when a multiplicative ramp never moves", function()
    -- Codex review, pass 1: a step of 1 under a cap of 20000 took 3.7 s (quadratic).
    local cfg = { base = 0.001, ramp = "multiplicative", step = 1, cap = 20000 }
    local t0 = os.clock()
    near(P.expectedTries(cfg), (1 - 0.999 ^ 20000) / 0.001, 1e-6)
    T.eq(P.hitBy(cfg, 20000), 1)
    local dt = os.clock() - t0
    T.truthy(dt < 0.25, ("took %.3f s"):format(dt)) -- linear: about 0.01 s
  end)

  T.it("give up past 100,000 attempts with no certain hit, and not before", function()
    T.eq(P.expectedTries({ base = 0, cap = 100000 }), 100000)
    T.raises(function() P.expectedTries({ base = 0, cap = 100001 }) end, "100,000 attempts")
    T.eq(P.hitBy({ base = 0.01 }, 1000000), 1) -- the miss chance underflows to 0 within the limit
    T.raises(function() P.hitBy({ base = 1e-9 }, 1000000) end, "100,000 attempts")
  end)

  T.it("rejects attempt counts that are not whole, and ramps too slow to ever finish", function()
    T.raises(function() P.hitBy({ base = 0.1 }, -1) end, "Rolls%.pity")
    T.raises(function() P.hitBy({ base = 0.1 }, 2.5) end, "Rolls%.pity")
    -- From 0, a 1e-9 ramp is still far from both certainty and convergence after 100,000 attempts.
    T.raises(function() P.expectedTries({ base = 0, ramp = "linear", step = 1e-9 }) end, "100,000 attempts")
    -- From 10 %, the same ramp converges long before certainty: about 1 / 0.1.
    near(P.expectedTries({ base = 0.1, ramp = "linear", step = 1e-9 }), 10, 1e-5)
  end)
end)

-- Reward weights after Curator's level offers (docs/research/curator-addon.md:92), with our own names.
local POOL = { { id = "decor", weight = 20 }, { id = "glimmer", weight = 20 }, { id = "roe", weight = 20 },
  { id = "food", weight = 10 }, { id = "visitor", weight = 8 }, { id = "relic", weight = 2 } }

local function copyOf(t)
  if type(t) ~= "table" then return t end
  local out = {}
  for k, v in pairs(t) do out[k] = copyOf(v) end
  return out
end

T.describe("Rolls.sample and Rolls.offer", function()
  T.it("maps each draw onto the entries still in the pool", function()
    -- weights a 1, b 3, c 0, d 4: u = 0.5 -> x = 4 -> d (c has no weight); then a 1, b 3: x = 2 -> b
    local pool = { { id = "a", weight = 1 }, { id = "b", weight = 3 }, { id = "c", weight = 0 }, { id = "d", weight = 4 } }
    T.deepEq(R.sample(script(0.5, 0.5), pool, 2), { "d", "b" })
    T.deepEq(R.sample(script(0, 0), { 101, 102, 103 }, 2), { 101, 102 }) -- plain ids weigh 1 each
  end)

  T.it("draws k distinct ids and never a zero-weight one", function()
    local pool = copyOf(POOL)
    pool[#pool + 1] = { id = "never", weight = 0 }
    for s = 1, 300 do
      local ids, seen = R.sample(R.newStream(s), pool, 3), {}
      T.eq(#ids, 3)
      for _, id in ipairs(ids) do
        T.falsy(seen[id], "duplicate " .. tostring(id))
        T.truthy(id ~= "never", "picked a zero-weight id")
        seen[id] = true
      end
    end
  end)

  T.it("takes exactly k draws, even when fewer ids are eligible", function()
    local c = counting(R.newStream(5))
    local ids = R.sample(c.rng, { { id = "a", weight = 1 }, { id = "b", weight = 0 }, { id = "c", weight = 2 } }, 5)
    T.eq(#ids, 2)
    T.eq(c.n, 5)
    T.deepEq(R.sample(c.rng, POOL, 0), {})
    T.eq(c.n, 5)
  end)

  T.it("includes each of n equal ids with probability k/n", function()
    local rng, N, counts, pool = R.newStream(R.seedFrom("sample", 1)), 20000, {}, {}
    for i = 1, 10 do pool[i], counts[i] = i, 0 end
    for _ = 1, N do
      for _, id in ipairs(R.sample(rng, pool, 3)) do counts[id] = counts[id] + 1 end
    end
    for i = 1, 10 do near(counts[i], N * 0.3, 4 * math.sqrt(N * 0.3 * 0.7), "id " .. i) end
  end)

  T.it("an offer is drawn once, then stays put through another rng, a reload and a reordered pool", function()
    local store = {}
    local ids, fresh = R.offer(R.newStream(R.seedFrom("offer", 1)), store, "keeper:5", POOL, 3)
    T.eq(fresh, true)
    T.eq(#ids, 3)
    local c = counting(R.newStream(99))
    local again, fresh2 = R.offer(c.rng, store, "keeper:5", POOL, 3)
    T.eq(fresh2, false)
    T.eq(c.n, 0) -- nothing rerolled
    T.deepEq(again, ids)
    local reloaded, reversed = copyOf(store), {} -- SavedVariables hand back a copy
    for i = #POOL, 1, -1 do reversed[#reversed + 1] = POOL[i] end
    T.deepEq(R.offer(R.newStream(7), reloaded, "keeper:5", reversed, 3), ids)
  end)

  T.it("stores plain ids, and the same seed redraws the same offer", function()
    local a, b = {}, {}
    R.offer(R.newStream(R.seedFrom("offer", 2)), a, "lvl", POOL, 3)
    R.offer(R.newStream(R.seedFrom("offer", 2)), b, "lvl", POOL, 3)
    T.deepEq(a, b)
    for _, id in ipairs(a.lvl) do T.eq(type(id), "string") end
  end)

  T.it("refuses a stored offer that is not a dense array of distinct ids, without drawing", function()
    -- Codex review, pass 1: corrupt saved offers were handed back as valid.
    local corrupt = { { "decor", "decor" }, { {} }, { [1] = "a", [3] = "b" }, { "a", nil, "c" }, { "a", chosen = "a" },
      { true } }
    for i, kept in ipairs(corrupt) do
      local c = counting(R.newStream(1))
      T.raises(function() R.offer(c.rng, { k = kept }, "k", { "a", "b" }, 2) end, "not a drawn offer", "case " .. i)
      T.eq(c.n, 0, "case " .. i .. " drew")
    end
    local ids, fresh = R.offer(script(), { k = {} }, "k", { "a" }, 1) -- an empty draw is still a drawn offer
    T.deepEq(ids, {})
    T.eq(fresh, false)
  end)

  T.it("rejects duplicate or missing ids, bad weights, a bad k and a corrupt store entry", function()
    T.raises(function() R.sample(script(0.5), { "a", "a" }, 1) end, "twice")
    T.raises(function() R.sample(script(0.5), { { weight = 1 } }, 1) end, "needs an id")
    T.raises(function() R.sample(script(0.5), { { id = "a", weight = -1 } }, 1) end, "weight 1")
    T.raises(function() R.sample(script(0.5), { "a" }, 1.5) end, "k must be")
    T.raises(function() R.sample(script(0.5), { "a" }, -1) end, "k must be")
    T.raises(function() R.offer(script(0.5), { k = "junk" }, "k", { "a" }, 1) end, "not a drawn offer")
    T.raises(function() R.sample(script(0.5), { 0 / 0 }, 1) end, "needs an id") -- NaN ids (Codex, pass 2)
    T.raises(function() R.offer(script(0.5), { k = { 0 / 0 } }, "k", { "a" }, 1) end, "not a drawn offer")
  end)
end)

T.describe("Rolls errors", function()
  T.it("point at the caller's line, not inside Rolls", function()
    local calls = {
      function() R.seedFrom(1.5) end,
      function() R.newStream(-1) end,
      function() R.pick(script(0.5), { -1 }) end,
      function() R.pick(script(2), { 1 }) end,
      function() R.chance(script(0.5), 2) end,
      function() R.skewed(script(0.5), 0, 1, -1) end,
      function() R.grade(0 / 0, {}, { "a" }) end,
      function() R.sample(script(0.5), { "a" }, -1) end,
      function() R.sample(script(0.5), { { id = "a", weight = -1 } }, 1) end,
      function() R.sample(script(2), { "a" }, 1) end,
      function() R.offer(script(0.5), {}, "k", { "a", "a" }, 1) end,
      function() R.pity.trial(script(0.5), { base = 2 }, {}, "k") end,
      function() R.pity.hitBy({ base = 0.5 }, -1) end,
      function() R.sample(script(0.5), { 0 / 0 }, 1) end,
      function() R.offer(script(0.5), { k = { 0 / 0 } }, "k", { "a" }, 1) end,
      -- missing tables and keys
      function() R.pick(script(0.5), nil) end,
      function() R.sample(script(0.5), nil, 1) end,
      function() R.offer(script(0.5), nil, "k", { "a" }, 1) end,
      function() R.offer(script(0.5), {}, nil, { "a" }, 1) end,
      function() R.offer(script(0.5), {}, "k", nil, 1) end,
      function() R.grade(1, nil, { "a" }) end,
      function() R.grade(1, {}, nil) end,
      function() R.pity.trial(script(0.5), { base = 0.5 }, nil, "k") end,
      function() R.pity.trial(script(0.5), { base = 0.5 }, {}, nil) end,
      function() R.pity.trial(script(0.5), { base = 0.5 }, {}, 0 / 0) end,
      function() R.pity.credit(nil, "k", 1) end,
      function() R.pity.credit({}, nil, 1) end,
      function() R.chance(nil, 0.5) end,
      function() R.grade(1.5, { 1, 2 }, { "a", nil, "c" }) end, -- a hole that #labels does not show
    }
    for i, fn in ipairs(calls) do
      local err = T.raises(fn, nil, "case " .. i)
      T.truthy(tostring(err):find("^tests/test_rolls%.lua:"), "case " .. i .. " points elsewhere: " .. tostring(err))
    end
  end)
end)

T.describe("Rolls performance", function()
  -- CPU time on this machine; the bounds leave about 10x headroom for a loaded box.
  T.it("100k draws take well under a second", function()
    local rng = R.newStream(R.seedFrom("perf", 1))
    local t0 = os.clock()
    for _ = 1, 100000 do rng() end
    local dt = os.clock() - t0
    T.truthy(dt < 0.25, ("100k draws took %.3f s"):format(dt)) -- measured about 0.015 s
  end)

  T.it("seeding a catch's stream costs well under a millisecond", function()
    local t0 = os.clock()
    for n = 1, 1000 do R.newStream(R.seedFrom("Player-1-0000000A", 1795000000, 6291, n, 1)) end
    local dt = os.clock() - t0
    T.truthy(dt < 0.25, ("1000 seeded streams took %.3f s"):format(dt)) -- measured about 0.03 s
  end)
end)

T.describe("Rolls.grade", function()
  T.it("buckets a value by ascending thresholds; a value on a threshold goes up", function()
    -- The draft quality tiers (docs/design/gdd.md K14, DEFAULT): Common 0-3, Uncommon 4-6,
    -- Rare 7-9, Epic 10-12, Legendary 13 and up.
    local tiers, cuts = { "Common", "Uncommon", "Rare", "Epic", "Legendary" }, { 4, 7, 10, 13 }
    local cases = { { -5, "Common", 1 }, { 0, "Common", 1 }, { 3, "Common", 1 }, { 4, "Uncommon", 2 },
      { 9.99, "Rare", 3 }, { 12, "Epic", 4 }, { 13, "Legendary", 5 }, { 99, "Legendary", 5 } }
    for _, c in ipairs(cases) do
      local label, i = R.grade(c[1], cuts, tiers)
      T.eq(label, c[2], "value " .. c[1])
      T.eq(i, c[3], "value " .. c[1])
    end
  end)

  T.it("turns uniform percentiles into the draft grade odds", function()
    -- docs/design/gdd.md K13 (DEFAULT): Runt 15 %, Slight 25 %, Sound 30 %, Hefty 22 %, Prize 6 %, Colossal 2 %
    local names, cuts = { "Runt", "Slight", "Sound", "Hefty", "Prize", "Colossal" }, { 0.15, 0.40, 0.70, 0.92, 0.98 }
    local rng, N, counts = R.newStream(R.seedFrom("grades", 1)), 100000, { 0, 0, 0, 0, 0, 0 }
    for _ = 1, N do
      local _, i = R.grade(rng(), cuts, names)
      counts[i] = counts[i] + 1
    end
    T.truthy(chiSquare(counts, { 0.15 * N, 0.25 * N, 0.30 * N, 0.22 * N, 0.06 * N, 0.02 * N }) < CHI2[5])
  end)

  T.it("rejects thresholds out of order, a label count that does not match, or NaN", function()
    T.raises(function() R.grade(1, { 4, 4 }, { "a", "b", "c" }) end, "Rolls.grade")
    T.raises(function() R.grade(1, { 7, 4 }, { "a", "b", "c" }) end, "Rolls.grade")
    T.raises(function() R.grade(1, { 4, 7 }, { "a", "b" }) end, "Rolls.grade")
    T.raises(function() R.grade(1, { 4 }, { "a", "b", "c" }) end, "Rolls.grade") -- one label too many
    T.raises(function() R.grade(0 / 0, { 4, 7 }, { "a", "b", "c" }) end, "Rolls.grade")
  end)
end)
