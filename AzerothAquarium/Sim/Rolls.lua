-- Rolls: deterministic, verifiable rolls for the rarity system. Implements
-- docs/design/brief.md#decided-brief-2026-12-01 ("a robust progression and rarity system").
-- Pure: no WoW API and no state of its own. Callers pass in streams and the tables they persist.
--
-- ALGORITHM, version 1 (Rolls.VERSION). This is enough to re-implement it bit for bit. Other
-- clients recompute shared rolls from their public inputs, so any change here must bump VERSION.
--
-- 1. seed = Rolls.seedFrom(a1, a2, ...), an integer in [0, 2^32).
--    Encode the inputs in order. A string s becomes "s" .. uint32le(#s) .. s, its raw bytes (the
--    client's text is UTF-8). An integer n with |n| < 2^53 becomes "i" .. int64le(n), two's
--    complement. Anything else is an error; nothing is hashed through tostring. Then
--    seed = MurmurHash3_x86_32(bytes, 0) (SMHasher, public domain; its published verification
--    value 0xB0F57EE3 is a test).
-- 2. rng = Rolls.newStream(seed). Expand the seed: w_j = fmix32((seed + j * 0x9e3779b9) mod 2^32)
--    for j = 1..6, where fmix32 is MurmurHash3's finaliser. The MRG32k3a state is then
--      x = (1 + w1 mod (m1-1), 1 + w2 mod (m1-1), 1 + w3 mod (m1-1)), m1 = 4294967087
--      y = (1 + w4 mod (m2-1), 1 + w5 mod (m2-1), 1 + w6 mod (m2-1)), m2 = 4294944443
--    Each rng() call steps MRG32k3a (L'Ecuyer 1999) exactly as RngStreams' U01 does:
--      p1 = (1403580 * x1 - 810728 * x0) mod m1;  x = (x1, x2, p1)
--      p2 = (527612 * y2 - 1370589 * y0) mod m2;  y = (y1, y2, p2)
--      u = (p1 - p2) * norm if p1 > p2, else (p1 - p2 + m1) * norm, with norm = 1 / (m1 + 1),
--    so u is in (0, 1). newStream also accepts six raw state words, which is how its tests check
--    it against L'Ecuyer's published outputs.
-- 3. Every primitive takes the same number of draws whatever its inputs. pick, chance, skewed and
--    pity.trial take 1. sample takes k, as does a fresh offer; an offer already drawn takes 0. A
--    verifier who replays the same calls on the same stream therefore stays in step. Each formula
--    is written beside its function. Give each purpose its own stream (for example
--    newStream(seedFrom(seed, "weight"))), so adding a roll later never shifts an existing one.
--
-- PORTABILITY. Integers stay below 2^53 and only + - * / and math.floor act on them, so every
-- IEEE-754 client computes the same bits. Lua's % is used only with power-of-two divisors, where
-- it is exact. MRG32k3a's moduli go through modm. There is no `bit` library: the client has one,
-- but the headless test runtime does not (docs/design/gdd.md section 6.1, judge-feasibility
-- finding 3), and how the client's library handles signs and large values is not client-verified.
-- XOR, shifts and 32-bit products are done exactly in arithmetic below. Only skewed and
-- percentile use `^` (the platform's pow), which can differ in the last bit between platforms, so
-- share and compare their results rounded (the draft save keeps weights in hundredths).
local _, ns = ...

local Rolls = {}
ns.Rolls = Rolls

Rolls.VERSION = 1

local floor, min, type, error, select, tostring, unpack, pairs =
  math.floor, math.min, type, error, select, tostring, unpack, pairs
local byte, char, concat, tremove = string.byte, string.char, table.concat, table.remove
local HUGE = math.huge

------------------------------------------------------------------------------------------------
-- Exact 32-bit arithmetic and MurmurHash3_x86_32.

local TWO32 = 4294967296

local POW2 = { [0] = 1 } -- exact powers of two, without `^` (pow goes through the platform libm)
for i = 1, 32 do POW2[i] = POW2[i - 1] * 2 end

local function isU32(v) return type(v) == "number" and v >= 0 and v < TWO32 and v == floor(v) end

-- XOR4[a * 16 + b + 1] = a XOR b, for 4-bit a and b.
local XOR4 = {}
for a = 0, 15 do
  for b = 0, 15 do
    local r, p, x, y = 0, 1, a, b
    for _ = 1, 4 do
      local xb, yb = x % 2, y % 2
      if xb ~= yb then r = r + p end
      x, y, p = (x - xb) / 2, (y - yb) / 2, p * 2
    end
    XOR4[a * 16 + b + 1] = r
  end
end

-- a XOR b for a, b in [0, 2^32), one nibble at a time (divisions by 16 are exact).
local function bxor(a, b)
  local r, p = 0, 1
  while a > 0 or b > 0 do
    local na, nb = a % 16, b % 16
    r = r + XOR4[na * 16 + nb + 1] * p
    a, b, p = (a - na) / 16, (b - nb) / 16, p * 16
  end
  return r
end

-- (a * b) mod 2^32 for a, b in [0, 2^32): split a into 16-bit halves so every product is < 2^48.
local function mul32(a, b)
  local ah = floor(a / 65536)
  local al = a - ah * 65536
  return ((ah * b) % 65536 * 65536 + al * b) % TWO32
end

local function rotl32(x, r)
  return (x * POW2[r]) % TWO32 + floor(x / POW2[32 - r])
end

-- MurmurHash3's finaliser (SMHasher src/MurmurHash3.cpp): h ^= h >> 16; h *= 0x85ebca6b;
-- h ^= h >> 13; h *= 0xc2b2ae35; h ^= h >> 16.
local function fmix32(h)
  h = bxor(h, floor(h / 65536))
  h = mul32(h, 2246822507) -- 0x85ebca6b
  h = bxor(h, floor(h / 8192))
  h = mul32(h, 3266489909) -- 0xc2b2ae35
  return bxor(h, floor(h / 65536))
end

local C1, C2 = 3432918353, 461845907 -- 0xcc9e2d51, 0x1b873593

local function mixK(k)
  return mul32(rotl32(mul32(k, C1), 15), C2)
end

local function murmur3(s, seed)
  local len = #s
  local nblocks = floor(len / 4)
  local h = seed
  for i = 0, nblocks - 1 do
    local b1, b2, b3, b4 = byte(s, 4 * i + 1, 4 * i + 4)
    h = bxor(h, mixK(b1 + b2 * 256 + b3 * 65536 + b4 * 16777216))
    h = (rotl32(h, 13) * 5 + 3864292196) % TWO32 -- h = rotl(h, 13) * 5 + 0xe6546b64
  end
  if len > nblocks * 4 then -- tail: bytes do not overlap, so k1 ^= b << n is an addition
    local b1, b2, b3 = byte(s, nblocks * 4 + 1, len)
    h = bxor(h, mixK(b1 + (b2 or 0) * 256 + (b3 or 0) * 65536))
  end
  return fmix32(bxor(h, len % TWO32))
end

-- MurmurHash3_x86_32 (Austin Appleby, SMHasher; public domain) of the raw bytes of string s.
-- Returns an integer in [0, 2^32). Exposed so other implementations can check themselves.
function Rolls.murmur3(s, seed)
  seed = seed or 0
  if type(s) ~= "string" then error("Rolls.murmur3: the data must be a string", 2) end
  if not isU32(seed) then error("Rolls.murmur3: the seed must be an integer in [0, 2^32)", 2) end
  return murmur3(s, seed)
end

------------------------------------------------------------------------------------------------
-- Seeds from public inputs.

local MAX_INT = 9007199254740992 -- 2^53: integers below this are exact doubles

local function isInt(v) return type(v) == "number" and v == floor(v) and v > -MAX_INT and v < MAX_INT end

-- count bytes of the integer n (0 <= n < 256^count), little-endian.
local function le(n, count)
  local out = {}
  for i = 1, count do
    local b = n % 256
    out[i] = b
    n = (n - b) / 256
  end
  return char(unpack(out))
end

-- int64 little-endian two's complement of an integer |n| < 2^53. A negative n is NOT (-n - 1).
local function int64(n)
  local neg = n < 0
  local v = neg and (-n - 1) or n
  local out = {}
  for i = 1, 8 do
    local b = v % 256
    out[i] = neg and 255 - b or b
    v = (v - b) / 256
  end
  return char(unpack(out))
end

local function encode(...)
  local n = select("#", ...)
  if n == 0 then error("Rolls: needs at least one seed input", 3) end
  local parts = {}
  for i = 1, n do
    local v = select(i, ...)
    if type(v) == "string" then
      parts[i] = "s" .. le(#v, 4) .. v
    elseif isInt(v) then
      parts[i] = "i" .. int64(v)
    else
      error("Rolls: seed input " .. i .. " must be a string or an integer below 2^53 in size, got "
        .. tostring(v), 3)
    end
  end
  return concat(parts)
end

-- The canonical bytes seedFrom hashes (see the header). Exposed for verifiers.
function Rolls.encode(...) return encode(...) end

-- Hash public inputs (strings and integers, in order) into a seed: an integer in [0, 2^32).
function Rolls.seedFrom(...) return murmur3(encode(...), 0) end

------------------------------------------------------------------------------------------------
-- Streams: MRG32k3a.

local M1, M2 = 4294967087, 4294944443
local A12, A13N, A21, A23N = 1403580, 810728, 527612, 1370589
local NORM = 1 / 4294967088 -- 1/(m1+1): the same double as RngStreams' 2.328306549295727688e-10
local GOLDEN = 2654435769 -- 0x9e3779b9

-- x mod m, exact, for integers with |x| < 2^53 and |x / m| < 2^21 (every use below: the largest
-- multiplier is a12 = 1403580). The correctly rounded x / m is then within 2^-33 of the true
-- quotient, while a quotient that is not an integer lies at least 1/m > 2^-32 from one, so
-- floor(x / m) is exact. (RngStreams adds m after truncating toward zero; floor needs no fix-up.)
local function modm(x, m) return x - floor(x / m) * m end

-- MRG32k3a (L'Ecuyer 1999), stepped exactly as RngStreams' U01. Products stay below 2^53.
local function mrg32k3a(x0, x1, x2, y0, y1, y2)
  return function()
    local p1 = modm(A12 * x1 - A13N * x0, M1)
    x0, x1, x2 = x1, x2, p1
    local p2 = modm(A21 * y2 - A23N * y0, M2)
    y0, y1, y2 = y1, y2, p2
    if p1 > p2 then return (p1 - p2) * NORM end
    return (p1 - p2 + M1) * NORM
  end
end

-- A seed in [0, 2^32), or six raw MRG32k3a state words { x0, x1, x2, y0, y1, y2 } (RngStreams'
-- order: x words in [0, m1), y words in [0, m2), neither triple all zero). Returns rng(): each
-- call gives the next double in (0, 1).
function Rolls.newStream(seed)
  if type(seed) == "table" then
    local ok = #seed == 6
    for i = 1, 6 do
      local v = seed[i]
      ok = ok and isInt(v) and v >= 0 and v < (i <= 3 and M1 or M2)
    end
    if not ok or seed[1] + seed[2] + seed[3] == 0 or seed[4] + seed[5] + seed[6] == 0 then
      error("Rolls.newStream: a state needs six words, x in [0, m1) and y in [0, m2), no triple all zero", 2)
    end
    return mrg32k3a(seed[1], seed[2], seed[3], seed[4], seed[5], seed[6])
  end
  if not isU32(seed) then error("Rolls.newStream: the seed must be an integer in [0, 2^32)", 2) end
  local w = {}
  for j = 1, 6 do w[j] = fmix32((seed + j * GOLDEN) % TWO32) end
  return mrg32k3a(1 + modm(w[1], M1 - 1), 1 + modm(w[2], M1 - 1), 1 + modm(w[3], M1 - 1),
    1 + modm(w[4], M2 - 1), 1 + modm(w[5], M2 - 1), 1 + modm(w[6], M2 - 1))
end

------------------------------------------------------------------------------------------------
-- Primitives. Each takes an rng: a newStream, or any function returning numbers in [0, 1).

local function checkTable(t, what, level)
  if type(t) ~= "table" then error("Rolls: " .. what .. " must be a table, got " .. tostring(t), level) end
  return t
end

local function checkKey(k, what, level)
  if k == nil or k ~= k then error("Rolls: " .. what .. " needs a key that is not nil or NaN", level) end
  return k
end

local function draw(rng, level)
  if type(rng) ~= "function" then error("Rolls: the rng must be a function, got " .. tostring(rng), level or 3) end
  local u = rng()
  if type(u) ~= "number" or not (u >= 0 and u < 1) then
    error("Rolls: the rng must return a number in [0, 1), got " .. tostring(u), level or 3)
  end
  return u
end

-- A weight is a number >= 0, not NaN; an infinite one fails the finite-total check after it.
local function checkWeight(w, i, level)
  if type(w) ~= "number" or w ~= w or w < 0 then
    error("Rolls: weight " .. i .. " must be a number >= 0, got " .. tostring(w), level)
  end
  return w
end

-- The first i whose running sum of weights (in order) exceeds x = u * total. A zero weight never
-- qualifies (it leaves the running sum unchanged). u < 1 keeps x below total, except when the
-- weights are so small (subnormal) that u * total rounds up to total; then the top of the range
-- goes to the last positive weight. nil when every weight is zero.
local function pickIndex(u, weights)
  local total = 0
  for i = 1, #weights do total = total + weights[i] end
  local x, c, last = u * total, 0, nil
  for i = 1, #weights do
    local w = weights[i]
    c = c + w
    if x < c then return i end
    if w > 0 then last = i end
  end
  return last
end

-- Weighted pick: 1 draw. list holds the weights, or tables whose weightKey field is the weight.
-- Returns i, list[i] (see pickIndex), or nil when every weight is zero (still 1 draw).
function Rolls.pick(rng, list, weightKey)
  checkTable(list, "pick's list", 3)
  local weights, total = {}, 0
  for i = 1, #list do
    local v = list[i]
    if weightKey ~= nil then v = type(v) == "table" and v[weightKey] or nil end
    weights[i] = checkWeight(v, i, 3)
    total = total + weights[i]
  end
  if total == HUGE then error("Rolls: the weights must add up to a finite total", 2) end
  local i = pickIndex(draw(rng), weights)
  if i then return i, list[i] end
  return nil
end

local function checkProbability(p, what)
  if type(p) ~= "number" or not (p >= 0 and p <= 1) then
    error("Rolls: " .. what .. " must be a probability in [0, 1], got " .. tostring(p), 3)
  end
  return p
end

-- Bernoulli trial: 1 draw. True when u < p, so p = 0 never succeeds and p = 1 always does.
function Rolls.chance(rng, p)
  checkProbability(p, "p")
  return draw(rng) < p
end

local function checkFinite(v, what)
  if type(v) ~= "number" or not (v > -HUGE and v < HUGE) then
    error(what .. " must be a finite number, got " .. tostring(v), 3)
  end
  return v
end

local function checkExponent(k, what)
  if type(k) ~= "number" or not (k > 0 and k < HUGE) then
    error(what .. " k must be a finite number > 0, got " .. tostring(k), 3)
  end
  return k
end

-- Skewed roll in [lo, hi] (The Fishing Log's rand^k weight, docs/research/fishing-log-addon.md A2):
-- 1 draw. floor = lo + (hi - lo) * lift; value = floor + (hi - floor) * u^k. k > 1 skews toward the
-- floor, k = 1 is uniform, k < 1 skews high. lift in [0, 1] (default 0) is the skill floor: it
-- raises the lowest roll and leaves the highest at hi. u^k goes through the platform's pow, so
-- compare rolled values across clients only after rounding them (e.g. to hundredths).
function Rolls.skewed(rng, lo, hi, k, lift)
  checkFinite(lo, "Rolls.skewed: lo")
  checkFinite(hi, "Rolls.skewed: hi")
  if hi < lo then error("Rolls.skewed: needs lo <= hi", 2) end
  if hi - lo == HUGE then error("Rolls.skewed: hi - lo must be finite", 2) end
  checkExponent(k, "Rolls.skewed:")
  lift = lift or 0
  if type(lift) ~= "number" or not (lift >= 0 and lift <= 1) then
    error("Rolls.skewed: lift must be in [0, 1], got " .. tostring(lift), 2)
  end
  local f = lo + (hi - lo) * lift
  return f + (hi - f) * draw(rng) ^ k
end

-- Where value sits in [lo, hi] once the skew is undone: ((value - lo) / (hi - lo))^(1/k), clamped
-- to [0, 1]. A roll with lift L never scores below L^(1/k). No draw.
function Rolls.percentile(value, lo, hi, k)
  checkFinite(value, "Rolls.percentile: value")
  checkFinite(lo, "Rolls.percentile: lo")
  checkFinite(hi, "Rolls.percentile: hi")
  if lo >= hi then error("Rolls.percentile: needs lo < hi", 2) end
  if hi - lo == HUGE then error("Rolls.percentile: hi - lo must be finite", 2) end
  checkExponent(k, "Rolls.percentile:")
  local t = (value - lo) / (hi - lo)
  if t <= 0 then return 0 end
  if t >= 1 then return 1 end
  return t ^ (1 / k)
end

-- Grade bucketing: no draw. thresholds are strictly ascending; labels has one more entry than
-- thresholds. Returns labels[i], i, where i - 1 is how many thresholds are <= value, so a value
-- equal to a threshold falls in the upper bucket.
function Rolls.grade(value, thresholds, labels)
  if type(value) ~= "number" or value ~= value then error("Rolls.grade: value must be a number", 2) end
  checkTable(thresholds, "grade's thresholds", 3)
  checkTable(labels, "grade's labels", 3)
  local n = #thresholds
  if #labels ~= n + 1 then error("Rolls.grade: needs exactly one more label than thresholds", 2) end
  for i = 1, n + 1 do
    if labels[i] == nil then error("Rolls.grade: label " .. i .. " is missing", 2) end
  end
  for i = 1, n do
    local t = thresholds[i]
    if type(t) ~= "number" or t ~= t or (i > 1 and t <= thresholds[i - 1]) then
      error("Rolls.grade: thresholds must be numbers in strictly ascending order", 2)
    end
  end
  local i = 1
  while i <= n and value >= thresholds[i] do i = i + 1 end
  return labels[i], i
end

------------------------------------------------------------------------------------------------
-- k of n without replacement, and offers that stay drawn.

-- The eligible ids of a pool (weight > 0, in pool order) and their weights. An entry is an id (a
-- string or number, weight 1) or a table { id = ..., [weightKey or "weight"] = w }.
local function poolOf(pool, k, weightKey)
  checkTable(pool, "the pool", 4)
  if not (isInt(k) and k >= 0) then error("Rolls: k must be an integer >= 0, got " .. tostring(k), 3) end
  local ids, weights, seen, total = {}, {}, {}, 0
  for i = 1, #pool do
    local v = pool[i]
    local id, w = v, 1
    if type(v) == "table" then id, w = v.id, v[weightKey or "weight"] end
    if (type(id) ~= "string" and type(id) ~= "number") or id ~= id then
      error("Rolls: pool entry " .. i .. " needs an id (a string or a number, not NaN)", 3)
    end
    if seen[id] then error("Rolls: pool id " .. tostring(id) .. " appears twice", 3) end
    seen[id] = true
    if checkWeight(w, i, 4) > 0 then ids[#ids + 1], weights[#weights + 1], total = id, w, total + w end
  end
  if total == HUGE then error("Rolls: the weights must add up to a finite total", 3) end
  return ids, weights
end

-- A stored offer must be exactly what sampleIds stores: a dense array of distinct ids and nothing
-- else (keep the player's choice in a table of its own).
local function isDrawnOffer(t)
  local n, count, seen = #t, 0, {}
  for k, v in pairs(t) do
    count = count + 1
    if type(k) ~= "number" or k < 1 or k > n or k ~= floor(k) then return false end
    if (type(v) ~= "string" and type(v) ~= "number") or v ~= v or seen[v] then return false end
    seen[v] = true
  end
  return count == n
end

local function sampleIds(rng, ids, weights, k)
  local out = {}
  for _ = 1, k do
    local u = draw(rng, 4)
    if #ids > 0 then
      local i = pickIndex(u, weights)
      out[#out + 1] = tremove(ids, i)
      tremove(weights, i)
    end
  end
  return out
end

-- k of n without replacement: exactly k draws. Each draw makes a weighted pick (as Rolls.pick)
-- among the entries still in the pool, in pool order, and removes it. Returns up to k distinct ids
-- in draw order; when fewer than k have weight > 0, the spare draws are still taken. Cost: k
-- draws and O(n * k) work, by design (fixed draw counts), so keep k to the size of an offer.
function Rolls.sample(rng, pool, k, weightKey)
  local ids, weights = poolOf(pool, k, weightKey)
  return sampleIds(rng, ids, weights, k)
end

-- An offer drawn once (Curator's level rewards, docs/research/curator-addon.md:92,233-235). If
-- store[key] already holds a draw, it comes back untouched and nothing is drawn; otherwise
-- Rolls.sample draws one, and a fresh array of its ids is stored and returned. Returns ids, fresh.
-- store is the caller's persisted table. Seeding rng from public facts (seedFrom(accountSeed,
-- "offer", key)) makes even a lost save redraw the same offer from the same pool.
function Rolls.offer(rng, store, key, pool, k, weightKey)
  checkTable(store, "the offer store", 3)
  checkKey(key, "an offer", 3)
  local kept = store[key]
  if kept ~= nil and (type(kept) ~= "table" or not isDrawnOffer(kept)) then
    error("Rolls.offer: store[" .. tostring(key) .. "] holds " .. type(kept) .. ", not a drawn offer", 2)
  end
  if kept then return kept, false end
  local ids, weights = poolOf(pool, k, weightKey)
  local drawn = sampleIds(rng, ids, weights, k)
  store[key] = drawn
  return drawn, true
end

------------------------------------------------------------------------------------------------
-- Bad-luck protection ("pity"). Self-contained, so the planned Sim/Pity system (visible counters,
-- docs/design/gdd.md section 10) can build on it or take it over. A configuration:
--   base  chance of the first attempt after a hit, in [0, 1]
--   ramp  nil (flat), "linear" or "multiplicative": how the chance grows with each miss
--   step  linear: added per miss (>= 0); multiplicative: factor per miss (>= 1)
--   cap   optional integer N >= 1: the Nth attempt since the last hit always hits
--   units optional integer U >= 1 (default 1): counter units per miss, so a partial miss can be
--         credited as fewer units (a get-away worth half a miss: U = 2, credit 1)
-- State is counters[key] = integer units since the last hit (nil means 0, and it holds at 2^53 - 1
-- at most), in a table the caller persists. Integers only, so SavedVariables store it exactly.
local Pity = {}
Rolls.pity = Pity

local function isCount(v) return isInt(v) and v >= 0 end

local MAX_UNITS = 1048576 -- 2^20 units per miss: a counter then needs 2^33 misses to near 2^53
-- A counter holds at 2^53 - 1, the largest exact integer it can be (a sum past it rounds to >= 2^53,
-- so min() lands here). checkPity keeps every cap's threshold below it, so a held counter still
-- gets its certain hit.
local MAX_COUNT = MAX_INT - 1

local function checkPity(cfg)
  if type(cfg) ~= "table" then error("Rolls.pity: the configuration must be a table", 3) end
  local base, ramp, step, cap, units = cfg.base, cfg.ramp, cfg.step, cfg.cap, cfg.units
  if type(base) ~= "number" or not (base >= 0 and base <= 1) then
    error("Rolls.pity: base must be a probability in [0, 1], got " .. tostring(base), 3)
  end
  if ramp == nil then
    if step ~= nil then error("Rolls.pity: a step needs a ramp (\"linear\" or \"multiplicative\")", 3) end
  elseif ramp == "linear" then
    if type(step) ~= "number" or not (step >= 0 and step < HUGE) then
      error("Rolls.pity: a linear step must be a finite number >= 0", 3)
    end
  elseif ramp == "multiplicative" then
    if type(step) ~= "number" or not (step >= 1 and step < HUGE) then
      error("Rolls.pity: a multiplicative step must be a finite factor >= 1", 3)
    end
  else
    error("Rolls.pity: ramp must be nil, \"linear\" or \"multiplicative\", got " .. tostring(ramp), 3)
  end
  if cap ~= nil and not (isCount(cap) and cap >= 1) then error("Rolls.pity: cap must be an integer >= 1", 3) end
  if units ~= nil and not (isCount(units) and units >= 1 and units <= MAX_UNITS) then
    error("Rolls.pity: units must be an integer in [1, 2^20]", 3)
  end
  if cap and (cap - 1) * (units or 1) >= MAX_INT then
    error("Rolls.pity: (cap - 1) * units must stay below 2^53", 3)
  end
  return units or 1
end

-- Chance of the next attempt after `units` of bad luck: 1 once units >= (cap - 1) * U; otherwise,
-- with m = floor(units / U) whole misses, linear: min(1, base + step * m); multiplicative:
-- min(1, base * r), 0 when base is 0, where r = step^m by binary exponentiation: r = 1, f = step;
-- while m > 0 do (if m is odd then r = r * f); f = f * f; m = floor(m / 2) end.
-- IEEE products in a fixed order, not pow, so every client computes the same bits, in O(log m).
local function pityChance(cfg, units, per)
  if cfg.cap and units >= (cfg.cap - 1) * per then return 1 end
  local m, p = floor(units / per), cfg.base
  if cfg.ramp == "linear" then
    p = p + cfg.step * m
  elseif cfg.ramp == "multiplicative" and p > 0 then
    local r, f = 1, cfg.step
    while m > 0 do
      if m % 2 == 1 then r = r * f end
      f, m = f * f, floor(m / 2)
    end
    p = p * r
  end
  if p > 1 then return 1 end
  return p
end

-- The chance the next attempt has after `units` of bad luck (an integer >= 0). No draw.
function Pity.chance(cfg, units)
  local per = checkPity(cfg)
  if not isCount(units) then error("Rolls.pity: units of bad luck must be an integer >= 0", 2) end
  return pityChance(cfg, units, per)
end

-- One attempt: 1 draw u. hit = u < chance; byPity = hit and u >= base, i.e. the base chance alone
-- would have missed (a roll changed by local state is "self-reported", gdd.md section 6.10).
-- counters[key] becomes 0 on a hit, or grows by U on a miss. Returns hit, byPity.
function Pity.trial(rng, cfg, counters, key)
  local per = checkPity(cfg)
  checkTable(counters, "the pity counters", 3)
  checkKey(key, "a pity counter", 3)
  local units = counters[key] or 0
  if not isCount(units) then error("Rolls.pity: counter " .. tostring(key) .. " must be an integer >= 0", 2) end
  local u = draw(rng)
  local hit = u < pityChance(cfg, units, per)
  counters[key] = hit and 0 or min(units + per, MAX_COUNT)
  return hit, hit and u >= cfg.base
end

-- Credit `units` of bad luck without an attempt (an integer >= 0). No draw. Returns the new count.
function Pity.credit(counters, key, units)
  checkTable(counters, "the pity counters", 3)
  checkKey(key, "a pity counter", 3)
  local cur = counters[key] or 0
  if not isCount(units) or not isCount(cur) then
    error("Rolls.pity: a credit and the counter it adds to must be integers >= 0", 2)
  end
  counters[key] = min(cur + units, MAX_COUNT)
  return counters[key]
end

-- Balancing helpers: exact, for a counter that starts at 0 (just after a hit) and grows only by
-- whole misses. T is the attempt that brings the first hit.
local ATTEMPT_LIMIT = 100000

-- E[T] = sum over n >= 0 of P(T > n), where P(T > n) is the product of (1 - chance) over the
-- first n attempts. With no cap, a chance that never moves is geometric: 1 / base, or math.huge
-- when base is 0. The sum ends at the first certain attempt, or as soon as adding P(T > n) no
-- longer changes it (every later term is no larger, so the double is final). Gives up (an error)
-- when neither happens within 100,000 attempts.
function Pity.expectedTries(cfg)
  local per = checkPity(cfg)
  local flat = cfg.ramp == nil or (cfg.ramp == "linear" and cfg.step == 0)
    or (cfg.ramp == "multiplicative" and (cfg.step == 1 or cfg.base == 0))
  if flat and not cfg.cap then
    if cfg.base == 0 then return HUGE end
    return 1 / cfg.base
  end
  local e, s = 0, 1 -- e = P(T > 0) + ... + P(T > n - 1); s = P(T > n)
  for n = 0, ATTEMPT_LIMIT - 1 do
    local p = pityChance(cfg, n * per, per)
    e = e + s
    if p >= 1 then return e end
    s = s * (1 - p)
    if e + s == e then return e end
  end
  error("Rolls.pity: no hit is certain within 100,000 attempts; give the configuration a cap", 2)
end

-- P(T <= n): the chance of at least one hit within the first n attempts (an integer >= 0). It is
-- 1 once an attempt is certain, or once 1 - P(no hit yet) rounds to 1 (it can only grow); past
-- 100,000 attempts with neither, it gives up (an error).
function Pity.hitBy(cfg, n)
  local per = checkPity(cfg)
  if not isCount(n) then error("Rolls.pity: n must be a whole number of attempts >= 0", 2) end
  local s = 1
  for j = 0, n - 1 do
    if j >= ATTEMPT_LIMIT then error("Rolls.pity: hitBy would need more than 100,000 attempts here", 2) end
    local p = pityChance(cfg, j * per, per)
    if p >= 1 then return 1 end
    s = s * (1 - p)
    if 1 - s == 1 then return 1 end
  end
  return 1 - s
end
