-- Pure, data-driven, two-parent genetics for fish (inherited traits and mutations).
-- Implements docs/design/owner-forks.md#decided-breeding-2026-12-01. Owned fish never die
-- (#decided-fish-care-2026-12-01), so a genotype a definition marks impossible is never produced:
-- it is excluded (predict) or re-rolled (newGenome, cross), never "killed".
--
-- The engine hard-codes no species and no traits. Callers pass a gene-definition table (defs):
--   defs = {
--     sexed = false,         -- optional; true gives every genome a sex ("F"/"M") and cross needs one of each
--     loci = {               -- ordered list (order fixes the serialized layout); 1 to 64 loci
--       { name = "morph",    -- identifier; unique across loci and traits; "sex" is reserved
--         kind = "discrete", -- Mendelian; or "additive" (one locus of a quantitative trait)
--         alleles = { "W", "g", "p", "s" }, -- 1 to 64 names of letters, digits, _ + -
--         freq = { W = 0.9, g = 0.05, p = 0.05 }, -- wild allele frequencies, summing to 1 (each 0 or at
--                            -- least 1e-9); an allele left out has frequency 0 and can still arise by mutation
--         mutation = { rate = 0.01, to = { g = 2, p = 2, s = 1 } }, -- optional: each transmitted allele
--                            -- copy mutates with probability `rate`; the new allele is drawn from the
--                            -- `to` weights with the current allele left out (default: every allele
--                            -- equally). A copy with no other target never mutates. A positive rate is at
--                            -- least 1e-9, a positive weight at least 1e-9 of the largest weight.
--         impossible = { { "s", "s" } }, -- optional unordered genotypes that can never exist
--         -- discrete only:
--         dominance = { "W", { "g", "p" }, "s" }, -- most to least dominant; a list is a tie (equal rank)
--         labels = { W = "wild", g = "gilded" },  -- optional phenotype label per allele (default: name)
--         blends = { { "g", "p", "opaline" } },   -- optional heterozygote label for two tied alleles;
--                            -- a tie without a blend shows both labels joined: "a+b" (co-dominance)
--         -- additive only:
--         effects = { ["+"] = 1, ["-"] = 0 },     -- a number in [-1e100, 1e100] for every allele
--       },
--     },
--     traits = {             -- optional quantitative traits over additive loci
--       { name = "size", loci = { "s1", "s2", "s3" }, min = 0.5, max = 2.0, env = { food = 0.1 } },
--       -- value = min + (max-min) * (G - Gmin) / (Gmax - Gmin) + sum(env weight * env[key]),
--       -- clamped to [min, max]; G sums both alleles' effects over the loci, and Gmin/Gmax are the
--       -- lowest/highest G any alleles allow. min and max lie in [-1e100, 1e100].
--     },
--     linkage = { { "morph", "s1", recombination = 0.1 } }, -- optional; a locus joins at most one pair;
--                            -- recombination fraction 0 or in [1e-9, 0.5] (0.5 behaves as unlinked); the
--                            -- two loci have at most 256 allele combinations (alleles of one x the other)
--   }
-- Treat a defs table as immutable once used: it is validated and compiled once, then cached.
local _, ns = ...

local Genetics = {}
ns.Genetics = Genetics

local floor, abs, huge, log, exp = math.floor, math.abs, math.huge, math.log, math.exp
local type, pairs, tostring, pcall, setmetatable = type, pairs, tostring, pcall, setmetatable
local byte, sub, find, concat, sort = string.byte, string.sub, string.find, table.concat, table.sort

Genetics.MAX_LOCI = 64
Genetics.MAX_ALLELES = 64

-- Explicit ASCII ranges: %a and %w follow the C locale, which could differ between clients.
local NAME_PATTERN = "^[A-Za-z_][A-Za-z0-9_]*$"
local ALLELE_PATTERN = "^[A-Za-z0-9_%+%-]+$"
local PAIR = 128 -- pair key = i * PAIR + j; allele indices stay below 64
local LIMIT = 1e100 -- bound on effects and trait ranges, so no sum, span or variance can overflow
-- Least positive frequency, mutation rate, relative mutation weight and recombination fraction: with
-- them no viable outcome's exact probability can underflow to 0 (the smallest stays above 1e-90).
local FLOOR = 1e-9

local DEFS_KEYS = { loci = true, traits = true, linkage = true, sexed = true }
local LOCUS_KEYS = { name = true, kind = true, alleles = true, freq = true, mutation = true, impossible = true,
  dominance = true, labels = true, blends = true, effects = true }
local ONLY = { discrete = { dominance = true, labels = true, blends = true }, additive = { effects = true } }
local MUTATION_KEYS = { rate = true, to = true }
local TRAIT_KEYS = { name = true, loci = true, min = true, max = true, env = true }

-- Serialized genomes use the URL-safe base64 alphabet: printable, no quotes, no '|' (the chat escape),
-- no spaces, so a string is safe in SavedVariables and in an addon message.
local ALPHABET = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_"
local ENC, DEC = {}, {}
for v = 0, 63 do
  local ch = sub(ALPHABET, v + 1, v + 1)
  ENC[v], DEC[byte(ch)] = ch, v
end
Genetics.CODEC_VERSION = 1

-- Polynomial hash of the first n bytes of s modulo a prime (all arithmetic stays exact in doubles).
local function polyHash(s, n, base, mod)
  local h = 0
  for k = 1, n do h = (h * base + byte(s, k)) % mod end
  return h
end

-- Checksum mod the prime 4093 (two base64 characters): it catches every single-character change and
-- every swap of two adjacent different characters.
local function checksum(s, n) return polyHash(s, n, 67, 4093) end

local function isFinite(v) return type(v) == "number" and v == v and v ~= huge and v ~= -huge end

-- Length of a proper list (keys exactly 1..n), or nil.
local function listLen(t)
  if type(t) ~= "table" then return nil end
  local n, count = #t, 0
  for k in pairs(t) do
    if type(k) ~= "number" or k < 1 or k > n or k ~= floor(k) then return nil end
    count = count + 1
  end
  if count ~= n then return nil end
  return n
end

local function unknownKey(t, allowed)
  for k in pairs(t) do
    if not allowed[k] then return tostring(k) end
  end
end

local function isName(v) return type(v) == "string" and #v <= 32 and find(v, NAME_PATTERN) ~= nil end

-- Cumulative weights over the indices 1..n with weight > 0, for sampling with one rng() draw.
local function cumTable(weights, n)
  local idx, w, cum, acc = {}, {}, {}, 0
  for i = 1, n do
    local x = weights[i] or 0
    if x > 0 then
      acc = acc + x
      idx[#idx + 1], w[#w + 1], cum[#cum + 1] = i, x, acc
    end
  end
  return { idx = idx, w = w, cum = cum, total = acc }
end

local function pick(ct, u) -- u in [0, ct.total)
  local cum = ct.cum
  for k = 1, #cum do
    if u < cum[k] then return ct.idx[k] end
  end
  return ct.idx[#cum]
end

-- Allele frequencies { allele = f } -> array by allele index, normalised; or nil and a reason.
local function parseFreq(L, f)
  if type(f) ~= "table" then return nil, "must map alleles to frequencies" end
  local freq, total = {}, 0
  for a, x in pairs(f) do
    local i = L.index[a]
    if not i then return nil, "unknown allele " .. tostring(a) end
    if not isFinite(x) or x < 0 then return nil, a .. " must be a number >= 0" end
    if x > 0 and x < FLOOR then return nil, a .. " is too small: a positive frequency must be at least 1e-9" end
    freq[i] = x
    total = total + x
  end
  if abs(total - 1) > 1e-6 then return nil, "frequencies sum to " .. total .. ", not 1" end
  for i = 1, L.n do freq[i] = (freq[i] or 0) / total end
  for i = 1, L.n do
    for j = i, L.n do
      if freq[i] > 0 and freq[j] > 0 and not L.impossible[i * PAIR + j] then return cumTable(freq, L.n) end
    end
  end
  return nil, "these frequencies allow no viable genotype"
end

local function compileDiscrete(L, d, where)
  local n = L.n
  local nr = listLen(d.dominance)
  if not nr or nr < 1 then return where .. ".dominance: must list the alleles from most to least dominant" end
  local rank = {}
  for r = 1, nr do
    local group = d.dominance[r]
    if type(group) == "string" then group = { group } end
    local ng = listLen(group)
    if not ng or ng < 1 then return where .. ".dominance[" .. r .. "]: must be an allele or a list of tied alleles" end
    for g = 1, ng do
      local i = L.index[group[g]]
      if not i then return where .. ".dominance[" .. r .. "]: unknown allele " .. tostring(group[g]) end
      if rank[i] then return where .. ".dominance: allele " .. group[g] .. " is listed twice" end
      rank[i] = r
    end
  end
  for i = 1, n do
    if not rank[i] then return where .. ".dominance: allele " .. L.alleles[i] .. " is missing" end
  end
  local label = {}
  if d.labels ~= nil then
    if type(d.labels) ~= "table" then return where .. ".labels: must map alleles to labels" end
    for a, lab in pairs(d.labels) do
      local i = L.index[a]
      if not i then return where .. ".labels: unknown allele " .. tostring(a) end
      if type(lab) ~= "string" or lab == "" then return where .. ".labels." .. a .. ": must be a non-empty string" end
      label[i] = lab
    end
  end
  for i = 1, n do label[i] = label[i] or L.alleles[i] end
  local blend = {}
  if d.blends ~= nil then
    local nb = listLen(d.blends)
    if not nb then return where .. ".blends: must be a list of { allele, allele, label }" end
    for k = 1, nb do
      local b, at = d.blends[k], where .. ".blends[" .. k .. "]"
      if listLen(b) ~= 3 then return at .. ": must be { allele, allele, label }" end
      local i, j = L.index[b[1]], L.index[b[2]]
      if not i or not j then return at .. ": unknown allele" end
      if i == j then return at .. ": needs two different alleles" end
      if rank[i] ~= rank[j] then return at .. ": " .. b[1] .. " and " .. b[2] .. " are not equally dominant, so it could never show" end
      if type(b[3]) ~= "string" or b[3] == "" then return at .. ": label must be a non-empty string" end
      if i > j then i, j = j, i end
      if blend[i * PAIR + j] then return at .. ": duplicate blend" end
      blend[i * PAIR + j] = b[3]
    end
  end
  -- Phenotype label of every unordered genotype (i <= j), so express is one lookup.
  L.pheno = {}
  for i = 1, n do
    for j = i, n do
      local lab
      if i == j or rank[i] < rank[j] then lab = label[i]
      elseif rank[j] < rank[i] then lab = label[j]
      else lab = blend[i * PAIR + j] or (label[i] .. "+" .. label[j]) end
      L.pheno[i * PAIR + j] = lab
    end
  end
end

local function compileAdditive(L, d, where)
  if type(d.effects) ~= "table" then return where .. ".effects: must give every allele a number" end
  L.effect = {}
  for a, e in pairs(d.effects) do
    local i = L.index[a]
    if not i then return where .. ".effects: unknown allele " .. tostring(a) end
    if not isFinite(e) or abs(e) > LIMIT then return where .. ".effects." .. a .. ": must be a number within [-1e100, 1e100]" end
    L.effect[i] = e
  end
  local lo, hi = huge, -huge
  for i = 1, L.n do
    local e = L.effect[i]
    if e == nil then return where .. ".effects: allele " .. L.alleles[i] .. " has no effect" end
    if e < lo then lo = e end
    if e > hi then hi = e end
  end
  -- Effects relative to the locus's lowest: trait sums add non-negative terms, so huge constant
  -- offsets never cancel away small differences.
  L.ceff, L.espan = {}, hi - lo
  for i = 1, L.n do L.ceff[i] = L.effect[i] - lo end
end

local function compileMutation(L, d, where)
  local n, m, to = L.n, d.mutation, nil
  L.rate = 0
  if m ~= nil then
    if type(m) ~= "table" then return where .. ".mutation: must be a table" end
    local bad = unknownKey(m, MUTATION_KEYS)
    if bad then return where .. ".mutation: unknown key " .. bad end
    if not isFinite(m.rate) or m.rate < 0 or m.rate > 1 then return where .. ".mutation.rate: must be a number in [0, 1]" end
    if m.rate > 0 and m.rate < FLOOR then return where .. ".mutation.rate: too small: a positive rate must be at least 1e-9" end
    L.rate = m.rate
    if m.to ~= nil then
      if type(m.to) ~= "table" then return where .. ".mutation.to: must map alleles to weights" end
      to = {}
      local total, top = 0, 0
      for a, w in pairs(m.to) do
        local i = L.index[a]
        if not i then return where .. ".mutation.to: unknown allele " .. tostring(a) end
        if not isFinite(w) or w < 0 then return where .. ".mutation.to." .. a .. ": must be a number >= 0" end
        to[i] = w
        total = total + w
        if w > top then top = w end
      end
      if L.rate > 0 and total <= 0 then return where .. ".mutation.to: a positive rate needs a target with weight > 0" end
      for a, w in pairs(m.to) do
        if w > 0 and w < FLOOR * top then
          return where .. ".mutation.to." .. a .. ": too small: a positive weight must be at least 1e-9 of the largest"
        end
      end
    end
  end
  -- Per source allele i: targets (current allele left out) as a cumulative table for sampling, and the
  -- exact distribution of one transmitted copy for predict.
  L.mutTo, L.mutOut = {}, {}
  -- Weights are scaled per source so its largest target weighs 1: sums cannot overflow and a tiny
  -- weight cannot vanish, so sampling and predict see the same probabilities.
  for i = 1, n do
    local top = 0
    for j = 1, n do
      local w = 1
      if to then w = to[j] or 0 end
      if j ~= i and w > top then top = w end
    end
    local idx, ws, cum, acc = {}, {}, {}, 0
    for j = 1, n do
      local w = 1
      if to then w = to[j] or 0 end
      if j ~= i and top > 0 then w = w / top else w = 0 end
      if w > 0 then
        acc = acc + w
        idx[#idx + 1], ws[#ws + 1], cum[#cum + 1] = j, w, acc
      end
    end
    if L.rate > 0 and acc > 0 then
      L.mutTo[i] = { idx = idx, cum = cum, total = acc }
      local out = {}
      if L.rate < 1 then out[1] = { i, 1 - L.rate } end
      for k = 1, #idx do out[#out + 1] = { idx[k], L.rate * (ws[k] / acc) } end
      L.mutOut[i] = out
    else
      L.mutOut[i] = { { i, 1 } }
    end
  end
end

local function compileLocus(d, pos)
  local where = "loci[" .. pos .. "]"
  if type(d) ~= "table" then return nil, where .. ": must be a table" end
  local bad = unknownKey(d, LOCUS_KEYS)
  if bad then return nil, where .. ": unknown key " .. bad end
  if not isName(d.name) then return nil, where .. ".name: must be an identifier of at most 32 characters" end
  where = where .. " (" .. d.name .. ")"
  if d.name == "sex" then return nil, where .. ": the name 'sex' is reserved" end
  local kind = d.kind
  if kind ~= "discrete" and kind ~= "additive" then return nil, where .. ".kind: must be 'discrete' or 'additive'" end
  for k in pairs(ONLY[kind == "discrete" and "additive" or "discrete"]) do
    if d[k] ~= nil then return nil, where .. ": '" .. k .. "' does not apply to a " .. kind .. " locus" end
  end
  local n = listLen(d.alleles)
  if not n or n < 1 or n > Genetics.MAX_ALLELES then
    return nil, where .. ".alleles: must be a list of 1 to " .. Genetics.MAX_ALLELES .. " alleles"
  end
  local L = { name = d.name, kind = kind, pos = pos, n = n, alleles = {}, index = {} }
  for i = 1, n do
    local a = d.alleles[i]
    if type(a) ~= "string" or #a > 16 or not find(a, ALLELE_PATTERN) then
      return nil, where .. ".alleles[" .. i .. "]: must be 1 to 16 letters, digits, _ + or -"
    end
    if L.index[a] then return nil, where .. ".alleles: duplicate allele " .. a end
    L.alleles[i], L.index[a] = a, i
  end
  L.impossible = {}
  if d.impossible ~= nil then
    local ni = listLen(d.impossible)
    if not ni then return nil, where .. ".impossible: must be a list of allele pairs" end
    for k = 1, ni do
      local p = d.impossible[k]
      if listLen(p) ~= 2 then return nil, where .. ".impossible[" .. k .. "]: must be a pair of alleles" end
      local i, j = L.index[p[1]], L.index[p[2]]
      if not i or not j then return nil, where .. ".impossible[" .. k .. "]: unknown allele" end
      if i > j then i, j = j, i end
      L.impossible[i * PAIR + j] = true
    end
  end
  local wild, why = parseFreq(L, d.freq)
  if not wild then return nil, where .. ".freq: " .. why end
  L.wild = wild
  why = compileMutation(L, d, where)
  if why then return nil, why end
  if kind == "discrete" then why = compileDiscrete(L, d, where) else why = compileAdditive(L, d, where) end
  if why then return nil, why end
  return L
end

local function compileTraits(c, defs, names)
  c.traits = {}
  if defs.traits == nil then return end
  local nt = listLen(defs.traits)
  if not nt then return "traits: must be a list" end
  for t = 1, nt do
    local d, where = defs.traits[t], "traits[" .. t .. "]"
    if type(d) ~= "table" then return where .. ": must be a table" end
    local bad = unknownKey(d, TRAIT_KEYS)
    if bad then return where .. ": unknown key " .. bad end
    if not isName(d.name) then return where .. ".name: must be an identifier of at most 32 characters" end
    where = where .. " (" .. d.name .. ")"
    if d.name == "sex" then return where .. ": the name 'sex' is reserved" end
    if names[d.name] then return where .. ": duplicate name " .. d.name end
    names[d.name] = true
    local nl = listLen(d.loci)
    if not nl or nl < 1 then return where .. ".loci: must list at least one additive locus" end
    local tr = { name = d.name, loci = {}, min = d.min, max = d.max, env = {} }
    local seen, range = {}, 0
    for k = 1, nl do
      local L = c.byName[d.loci[k]]
      if not L then return where .. ".loci: unknown locus " .. tostring(d.loci[k]) end
      if L.kind ~= "additive" then return where .. ".loci: " .. L.name .. " is not an additive locus" end
      if seen[L] then return where .. ".loci: " .. L.name .. " is listed twice" end
      seen[L] = true
      tr.loci[k] = L
      range = range + 2 * L.espan
    end
    if not isFinite(d.min) or not isFinite(d.max) or d.min >= d.max then
      return where .. ": min and max must be finite numbers with min < max"
    end
    if abs(d.min) > LIMIT or abs(d.max) > LIMIT then return where .. ": min and max must lie within [-1e100, 1e100]" end
    if not isFinite(range) or range <= 0 then return where .. ": its loci's allele effects never differ, so it cannot vary" end
    tr.range = range -- the span of G, the sum of both alleles' effects over the loci
    if d.env ~= nil then
      if type(d.env) ~= "table" then return where .. ".env: must map environment keys to weights" end
      for key, w in pairs(d.env) do
        if type(key) ~= "string" then return where .. ".env: keys must be strings" end
        if not isFinite(w) then return where .. ".env." .. key .. ": must be a finite number" end
        tr.env[#tr.env + 1] = { key = key, w = w }
      end
      sort(tr.env, function(x, y) return x.key < y.key end)
    end
    c.traits[t] = tr
  end
end

local function compileLinkage(c, defs)
  local partner = {}
  if defs.linkage ~= nil then
    local nl = listLen(defs.linkage)
    if not nl then return "linkage: must be a list" end
    for k = 1, nl do
      local e, where = defs.linkage[k], "linkage[" .. k .. "]"
      if type(e) ~= "table" then return where .. ": must be { locus, locus, recombination = r }" end
      for key in pairs(e) do
        if key ~= 1 and key ~= 2 and key ~= "recombination" then return where .. ": unknown key " .. tostring(key) end
      end
      local A, B = c.byName[e[1]], c.byName[e[2]]
      if not A or not B then return where .. ": unknown locus" end
      if A == B then return where .. ": a locus cannot be linked to itself" end
      if A.n * B.n > 256 then
        return where .. ": linked loci may have at most 256 allele combinations, not " .. A.n * B.n .. " (predict costs their square)"
      end
      if partner[A] or partner[B] then return where .. ": a locus may join only one linkage pair" end
      local r = e.recombination
      if not isFinite(r) or r < 0 or r > 0.5 then return where .. ".recombination: must be a number in [0, 0.5]" end
      if r > 0 and r < FLOOR then return where .. ".recombination: too small: a positive fraction must be at least 1e-9" end
      partner[A], partner[B] = { L = B, r = r }, { L = A, r = r }
    end
  end
  -- Inheritance units in defs order: a single locus, or a linked pair { a = earlier, b = later, r }.
  c.units = {}
  local placed = {}
  for p = 1, #c.loci do
    local L = c.loci[p]
    if not placed[L] then
      placed[L] = true
      local link = partner[L]
      if link then
        placed[link.L] = true
        c.units[#c.units + 1] = { a = L, b = link.L, r = link.r }
      else
        c.units[#c.units + 1] = { a = L }
      end
    end
  end
end

local function compile(defs) -- defs is a table (compileCached checks)
  local bad = unknownKey(defs, DEFS_KEYS)
  if bad then return nil, "defs: unknown key " .. bad end
  if defs.sexed ~= nil and type(defs.sexed) ~= "boolean" then return nil, "defs.sexed: must be a boolean" end
  local n = listLen(defs.loci)
  if not n or n < 1 then return nil, "defs.loci: must be a list of at least one locus" end
  if n > Genetics.MAX_LOCI then return nil, "defs.loci: at most " .. Genetics.MAX_LOCI .. " loci" end
  local c = { sexed = defs.sexed == true, loci = {}, byName = {} }
  local names = {}
  for p = 1, n do
    local L, why = compileLocus(defs.loci[p], p)
    if not L then return nil, why end
    if names[L.name] then return nil, "loci[" .. p .. "]: duplicate name " .. L.name end
    names[L.name] = true
    c.loci[p], c.byName[L.name] = L, L
  end
  local why = compileTraits(c, defs, names) or compileLinkage(c, defs)
  if why then return nil, why end
  -- The codec's fingerprint of what a string's meaning depends on: sexed, each locus's name and
  -- alleles, and which loci are linked (a linked pair's order is its phase).
  local text = { c.sexed and "sexed" or "unsexed" }
  for p = 1, n do text[p + 1] = c.loci[p].name .. ":" .. concat(c.loci[p].alleles, ",") end
  for k = 1, #c.units do
    local u = c.units[k]
    if u.b then text[#text + 1] = "link:" .. u.a.name .. "+" .. u.b.name end
  end
  text = concat(text, ";")
  c.fingerprint = polyHash(text, #text, 131, 262139) -- 18 bits: three base64 characters
  c.strLen = 1 + 3 + (c.sexed and 1 or 0) + 2 * n + 2
  -- Which units carry each trait's loci (for predict's exact convolution).
  for t = 1, #c.traits do
    local tr, member = c.traits[t], {}
    for k = 1, #tr.loci do member[tr.loci[k]] = true end
    tr.units = {}
    for k = 1, #c.units do
      local u = c.units[k]
      local inA, inB = member[u.a] == true, u.b ~= nil and member[u.b] == true
      if inA or inB then tr.units[#tr.units + 1] = { u = u, inA = inA, inB = inB } end
    end
  end
  return c
end

-- Compiled defs, keyed weakly by the caller's table.
local compiled = setmetatable({}, { __mode = "k" })

local function compileCached(defs)
  if type(defs) ~= "table" then return nil, "defs must be a table" end
  local c = compiled[defs]
  if c then return c end
  local ok, res, why = pcall(compile, defs)
  if not ok then return nil, type(res) == "string" and res or "defs could not be read" end
  if not res then return nil, why end
  compiled[defs] = res
  return res
end

-- validateDefs(defs) -> true, or nil and a reason. Never errors. Always re-validates.
function Genetics.validateDefs(defs)
  if type(defs) == "table" then compiled[defs] = nil end
  local c, why = compileCached(defs)
  if not c then return nil, why end
  return true
end

local MAX_TRIES = 32 -- direct re-rolls before sampling the exact viable distribution instead

local function prepare(defs, who)
  local c, why = compileCached(defs)
  if not c then error(who .. ": invalid defs: " .. why, 3) end
  return c
end

local function checkRng(rng, who)
  if type(rng) ~= "function" then error(who .. ": rng must be a function returning a number in [0, 1)", 3) end
end

local function viable(L, i, j)
  if i > j then i, j = j, i end
  return not L.impossible[i * PAIR + j]
end

-- Canonical order: an unlinked pair sorted by allele index; a linked pair's two haplotypes sorted
-- together (by the earlier locus, then the later), which keeps the phase. Every genome the engine
-- returns is canonical, so equal genomes compare (and hash, and serialize) equal.
local function canonicalize(c, idx)
  for k = 1, #c.units do
    local u = c.units[k]
    local a = 2 * u.a.pos
    if u.b then
      local b = 2 * u.b.pos
      if idx[a - 1] > idx[a] or (idx[a - 1] == idx[a] and idx[b - 1] > idx[b]) then
        idx[a - 1], idx[a], idx[b - 1], idx[b] = idx[a], idx[a - 1], idx[b], idx[b - 1]
      end
    elseif idx[a - 1] > idx[a] then
      idx[a - 1], idx[a] = idx[a], idx[a - 1]
    end
  end
end

-- idx: allele indices, locus p at 2p-1 and 2p. Returns a canonical genome { [locus] = { a1, a2 } },
-- plus sex ("F"/"M") when the definition is sexed.
local function toGenome(c, idx, sex)
  canonicalize(c, idx)
  local g = {}
  for p = 1, #c.loci do
    local L = c.loci[p]
    g[L.name] = { L.alleles[idx[2 * p - 1]], L.alleles[idx[2 * p]] }
  end
  g.sex = sex
  return g
end

local function drawSex(rng) return rng() < 0.5 and "F" or "M" end

-- One wild locus: two independent draws from the frequencies, re-rolled while impossible.
local function drawWild(L, ct, rng)
  for _ = 1, MAX_TRIES do
    local i, j = pick(ct, rng() * ct.total), pick(ct, rng() * ct.total)
    if viable(L, i, j) then return i, j end
  end
  -- Rarely needed: sample the viable ordered pairs exactly, by Hardy-Weinberg weight.
  local is, js, ws, n = {}, {}, {}, 0
  for x = 1, #ct.idx do
    for y = 1, #ct.idx do
      if viable(L, ct.idx[x], ct.idx[y]) then
        n = n + 1
        is[n], js[n], ws[n] = ct.idx[x], ct.idx[y], ct.w[x] * ct.w[y]
      end
    end
  end
  local exact = cumTable(ws, n)
  local k = pick(exact, rng() * exact.total)
  return is[k], js[k]
end

local NEW_KEYS = { freq = true, sex = true }

-- newGenome(defs, rng, opts) -> a wild-type genome drawn from the per-locus allele frequencies.
-- opts.freq = { [locus] = { [allele] = f } } overrides a locus's frequencies (e.g. per zone);
-- opts.sex = "F" or "M" picks the sex of a sexed genome (default: 1:1 at random).
function Genetics.newGenome(defs, rng, opts)
  local c = prepare(defs, "newGenome")
  checkRng(rng, "newGenome")
  local tables = {}
  if opts ~= nil then
    if type(opts) ~= "table" then error("newGenome: opts must be a table", 2) end
    local bad = unknownKey(opts, NEW_KEYS)
    if bad then error("newGenome: unknown option " .. bad, 2) end
    if opts.freq ~= nil then
      if type(opts.freq) ~= "table" then error("newGenome: opts.freq must map loci to allele frequencies", 2) end
      for name, f in pairs(opts.freq) do
        local L = c.byName[name]
        if not L then error("newGenome: opts.freq: unknown locus " .. tostring(name), 2) end
        local ct, why = parseFreq(L, f)
        if not ct then error("newGenome: opts.freq." .. name .. ": " .. why, 2) end
        tables[L] = ct
      end
    end
    if opts.sex ~= nil then
      if not c.sexed then error("newGenome: opts.sex given but the definition is not sexed", 2) end
      if opts.sex ~= "F" and opts.sex ~= "M" then error("newGenome: opts.sex must be 'F' or 'M'", 2) end
    end
  end
  local idx = {}
  for p = 1, #c.loci do
    local L = c.loci[p]
    idx[2 * p - 1], idx[2 * p] = drawWild(L, tables[L] or L.wild, rng)
  end
  local sex
  if c.sexed then sex = (opts and opts.sex) or drawSex(rng) end
  return toGenome(c, idx, sex)
end

-- Genome -> allele indices (locus p at 2p-1 and 2p). Errors on a malformed or impossible genome.
local function toIndices(c, g, who)
  if type(g) ~= "table" then error(who .. ": genome must be a table", 3) end
  local idx = {}
  for p = 1, #c.loci do
    local L = c.loci[p]
    local pair = g[L.name]
    if type(pair) ~= "table" then error(who .. ": genome has no pair for locus " .. L.name, 3) end
    local i, j = L.index[pair[1]], L.index[pair[2]]
    if not i or not j or pair[3] ~= nil then error(who .. ": locus " .. L.name .. " needs exactly two of its alleles", 3) end
    if not viable(L, i, j) then error(who .. ": locus " .. L.name .. " holds an impossible genotype", 3) end
    idx[2 * p - 1], idx[2 * p] = i, j
  end
  if c.sexed and g.sex ~= "F" and g.sex ~= "M" then error(who .. ": a sexed genome needs sex 'F' or 'M'", 3) end
  return idx
end

local function envShift(tr, env, who)
  if env == nil then return 0 end
  local e = 0
  for k = 1, #tr.env do
    local term = tr.env[k]
    local v = env[term.key]
    if v ~= nil then
      if not isFinite(v) then error(who .. ": env." .. term.key .. " must be a finite number", 3) end
      e = e + term.w * v
    end
  end
  if not isFinite(e) then error(who .. ": the env terms overflow", 3) end
  return e
end

-- span * sum / range: sum (of centred effects, so 0 is the lowest G) as its share of the trait's span.
-- With span >= 1 it multiplies first, so a tiny sum cannot underflow before it is scaled up; the
-- product stays finite because effects and ranges are bounded by 1e100.
local function share(tr, sum)
  local span = tr.max - tr.min
  if span >= 1 then return (span * sum) / tr.range end
  return span * (sum / tr.range)
end

-- The unclamped value: min, plus sum's share of the span, plus shift.
local function rawValue(tr, sum, shift)
  return tr.min + share(tr, sum) + shift
end

local function traitValue(tr, sum, shift)
  local v = rawValue(tr, sum, shift)
  if v < tr.min then return tr.min end
  if v > tr.max then return tr.max end
  return v
end

-- express(defs, genome, env) -> phenotype { [discrete locus] = label, [quantitative trait] = number }.
-- env (optional) holds the numbers the traits' env weights read; a missing key counts as 0.
function Genetics.express(defs, genome, env)
  local c = prepare(defs, "express")
  local idx = toIndices(c, genome, "express")
  if env ~= nil and type(env) ~= "table" then error("express: env must be a table or nil", 2) end
  local out = {}
  for p = 1, #c.loci do
    local L = c.loci[p]
    if L.pheno then
      local i, j = idx[2 * p - 1], idx[2 * p]
      if i > j then i, j = j, i end
      out[L.name] = L.pheno[i * PAIR + j]
    end
  end
  for t = 1, #c.traits do
    local tr = c.traits[t]
    local sum = 0
    for k = 1, #tr.loci do
      local L = tr.loci[k]
      sum = sum + L.ceff[idx[2 * L.pos - 1]] + L.ceff[idx[2 * L.pos]]
    end
    out[tr.name] = traitValue(tr, sum, envShift(tr, env, "express"))
  end
  if c.sexed then out.sex = genome.sex end
  return out
end

-- One allele copy passes into a gamete, mutating with the locus's rate.
local function transmit(L, i, rng)
  local mt = L.mutTo[i]
  if mt and rng() < L.rate then return pick(mt, rng() * mt.total) end
  return i
end

-- Draws one inheritance unit straight from the parents into idx; true when every locus is viable.
local function drawUnit(u, ia, ib, rng, idx)
  local LA, LB = u.a, u.b
  local p = LA.pos
  if not LB then
    idx[2 * p - 1] = transmit(LA, ia[2 * p - (rng() < 0.5 and 1 or 0)], rng)
    idx[2 * p] = transmit(LA, ib[2 * p - (rng() < 0.5 and 1 or 0)], rng)
    return viable(LA, idx[2 * p - 1], idx[2 * p])
  end
  -- Each parent passes one haplotype (h = 1: element 1 of its pairs, h = 0: element 2); with
  -- probability r the later locus comes from the other haplotype (a crossover).
  local q, r = LB.pos, u.r
  local h = rng() < 0.5 and 1 or 0
  local hb = (r > 0 and rng() < r) and 1 - h or h
  idx[2 * p - 1] = transmit(LA, ia[2 * p - h], rng)
  idx[2 * q - 1] = transmit(LB, ia[2 * q - hb], rng)
  h = rng() < 0.5 and 1 or 0
  hb = (r > 0 and rng() < r) and 1 - h or h
  idx[2 * p] = transmit(LA, ib[2 * p - h], rng)
  idx[2 * q] = transmit(LB, ib[2 * q - hb], rng)
  return viable(LA, idx[2 * p - 1], idx[2 * p]) and viable(LB, idx[2 * q - 1], idx[2 * q])
end

-- Exact distribution of the allele copy (or haplotype) one parent passes, mutation included.
local function addCopy(d, L, src, w)
  local out = L.mutOut[src]
  for k = 1, #out do
    local o = out[k]
    d[o[1]] = (d[o[1]] or 0) + w * o[2]
  end
end

local function singleGametes(L, i1, i2)
  local d = {}
  addCopy(d, L, i1, 0.5)
  addCopy(d, L, i2, 0.5)
  return d
end

-- Haplotype key x * PAIR + y: x at the earlier locus, y at the later.
local function linkedGametes(LA, LB, r, x1, y1, x2, y2)
  local d = {}
  local pre = { x1, y1, (1 - r) / 2, x2, y2, (1 - r) / 2, x1, y2, r / 2, x2, y1, r / 2 }
  for k = 1, 10, 3 do
    local w = pre[k + 2]
    if w > 0 then
      local ox, oy = LA.mutOut[pre[k]], LB.mutOut[pre[k + 1]]
      for m = 1, #ox do
        for n = 1, #oy do
          local key = ox[m][1] * PAIR + oy[n][1]
          d[key] = (d[key] or 0) + w * ox[m][2] * oy[n][2]
        end
      end
    end
  end
  return d
end

-- Exact offspring distribution of one unit, restricted to viable outcomes:
-- { [outcome key] = probability } and the viable total (nil when nothing is viable). A single
-- locus's key is lo * PAIR + hi; a linked pair's is loHap * PAIR^2 + hiHap (canonical order).
local function unitOffspring(u, ia, ib)
  local LA, LB = u.a, u.b
  local p = LA.pos
  local acc, total = {}, 0
  if LB then
    local q = LB.pos
    local ga = linkedGametes(LA, LB, u.r, ia[2 * p - 1], ia[2 * q - 1], ia[2 * p], ia[2 * q])
    local gb = linkedGametes(LA, LB, u.r, ib[2 * p - 1], ib[2 * q - 1], ib[2 * p], ib[2 * q])
    for ka, pa in pairs(ga) do
      for kb, pb in pairs(gb) do
        local lo, hi = ka, kb
        if lo > hi then lo, hi = hi, lo end
        if viable(LA, floor(lo / PAIR), floor(hi / PAIR)) and viable(LB, lo % PAIR, hi % PAIR) then
          local key = lo * PAIR * PAIR + hi
          acc[key] = (acc[key] or 0) + pa * pb
          total = total + pa * pb
        end
      end
    end
  else
    local ga = singleGametes(LA, ia[2 * p - 1], ia[2 * p])
    local gb = singleGametes(LA, ib[2 * p - 1], ib[2 * p])
    for x, pa in pairs(ga) do
      for y, pb in pairs(gb) do
        local lo, hi = x, y
        if lo > hi then lo, hi = hi, lo end
        if viable(LA, lo, hi) then
          acc[lo * PAIR + hi] = (acc[lo * PAIR + hi] or 0) + pa * pb
          total = total + pa * pb
        end
      end
    end
  end
  if total <= 0 then return nil end
  return acc, total
end

-- Writes an outcome key of unit u into idx.
local function writeOutcome(u, key, idx)
  local p = u.a.pos
  if u.b then
    local q = u.b.pos
    local lo, hi = floor(key / (PAIR * PAIR)), key % (PAIR * PAIR)
    idx[2 * p - 1], idx[2 * q - 1] = floor(lo / PAIR), lo % PAIR
    idx[2 * p], idx[2 * q] = floor(hi / PAIR), hi % PAIR
  else
    idx[2 * p - 1], idx[2 * p] = floor(key / PAIR), key % PAIR
  end
end

-- After MAX_TRIES failed re-rolls: sample the exact viable distribution (keys sorted so the draw
-- never depends on table order). False when the unit has no viable outcome at all.
local function drawExact(u, ia, ib, rng, idx)
  local acc, total = unitOffspring(u, ia, ib)
  if not acc then return false end
  local keys = {}
  for key in pairs(acc) do keys[#keys + 1] = key end
  sort(keys)
  local x, chosen = rng() * total, keys[#keys]
  for n = 1, #keys do
    x = x - acc[keys[n]]
    if x < 0 then chosen = keys[n]; break end
  end
  writeOutcome(u, chosen, idx)
  return true
end

-- cross(defs, a, b, rng) -> a child genome, or nil and a reason when these parents can have no
-- viable child. Per locus, one allele from each parent (segregation); a linked pair passes as
-- haplotypes with crossovers; each copy then mutates at its locus's rate. A unit whose outcome is
-- impossible is re-rolled whole, which samples exactly the viable offspring distribution.
function Genetics.cross(defs, a, b, rng)
  local c = prepare(defs, "cross")
  local ia = toIndices(c, a, "cross: parent a")
  local ib = toIndices(c, b, "cross: parent b")
  checkRng(rng, "cross")
  if c.sexed and a.sex == b.sex then return nil, "parents must be of opposite sex" end
  local idx = {}
  for k = 1, #c.units do
    local u = c.units[k]
    local ok, tries = drawUnit(u, ia, ib, rng, idx), 1
    while not ok and tries < MAX_TRIES do
      ok, tries = drawUnit(u, ia, ib, rng, idx), tries + 1
    end
    if not ok and not drawExact(u, ia, ib, rng, idx) then
      return nil, "these parents can have no viable offspring at locus " .. u.a.name .. (u.b and ("/" .. u.b.name) or "")
    end
  end
  return toGenome(c, idx, c.sexed and drawSex(rng) or nil)
end

local PAIR2 = PAIR * PAIR

local function addMarginal(out, L, i, j, pr)
  if i > j then i, j = j, i end
  local gt = out.genotypes[L.name]
  if not gt then gt = {}; out.genotypes[L.name] = gt end
  local name = L.alleles[i] .. "/" .. L.alleles[j]
  gt[name] = (gt[name] or 0) + pr
  if L.pheno then
    local ds = out.discrete[L.name]
    if not ds then ds = {}; out.discrete[L.name] = ds end
    local lab = L.pheno[i * PAIR + j]
    ds[lab] = (ds[lab] or 0) + pr
  end
end

Genetics.MAX_SUPPORT = 65536 -- most distinct allele sums predict enumerates for a clamped trait

-- Exact mean and variance of a quantitative trait, or nil when that would need more than
-- MAX_SUPPORT distinct sums. Units are independent, so when no outcome can reach the clamp the value
-- is linear in the allele sum G and the moments simply add; otherwise every distinct G is
-- enumerated and pushed through the same mapping express uses (environment term and clamp).
local function traitMoments(tr, dists, shift)
  local parts, lo, hi = {}, 0, 0
  for k = 1, #tr.units do
    local m = tr.units[k]
    local u = m.u
    local LA, LB, cd = u.a, u.b, {}
    for key, pr in pairs(dists[u]) do
      local sum = 0
      if LB then
        local klo, khi = floor(key / PAIR2), key % PAIR2
        if m.inA then sum = sum + LA.ceff[floor(klo / PAIR)] + LA.ceff[floor(khi / PAIR)] end
        if m.inB then sum = sum + LB.ceff[klo % PAIR] + LB.ceff[khi % PAIR] end
      else
        sum = LA.ceff[floor(key / PAIR)] + LA.ceff[key % PAIR]
      end
      cd[sum] = (cd[sum] or 0) + pr
    end
    local clo, chi = huge, -huge
    for c in pairs(cd) do
      if c < clo then clo = c end
      if c > chi then chi = c end
    end
    parts[k], lo, hi = cd, lo + clo, hi + chi
  end
  -- The mapped value always lies in [min, max] up to rounding, so only the environment term can reach
  -- the clamp; a reach within 1e-9 of the span counts as rounding.
  local tol = 1e-9 * (tr.max - tr.min)
  if rawValue(tr, lo, shift) >= tr.min - tol and rawValue(tr, hi, shift) <= tr.max + tol then
    -- Each unit's contribution in trait units (non-negative shares, no cancellation); squared
    -- deviations are taken in trait units too, so a tiny variance cannot underflow.
    local meanT, var = 0, 0
    for k = 1, #parts do
      local m = 0
      for c, pr in pairs(parts[k]) do m = m + pr * share(tr, c) end
      for c, pr in pairs(parts[k]) do
        local d = share(tr, c) - m
        var = var + pr * d * d
      end
      meanT = meanT + m
    end
    return { mean = tr.min + meanT + shift, variance = var }
  end
  -- The clamp can bite: enumerate the distinct sums. Probabilities are kept as logarithms, because a
  -- product over many units can fall below the smallest double (e.g. 20 rare mutations: 1e-360) while
  -- its share of the moments, probability times value, is still representable.
  local gd = { [0] = 0 }
  for k = 1, #parts do
    local lp = {}
    for c, pr in pairs(parts[k]) do lp[c] = log(pr) end
    local nd, size = {}, 0
    for g1, l1 in pairs(gd) do
      for g2, l2 in pairs(lp) do
        local g, l = g1 + g2, l1 + l2
        local cur = nd[g]
        if cur == nil then
          size = size + 1
          if size > Genetics.MAX_SUPPORT then return nil end
          nd[g] = l
        elseif cur >= l then
          nd[g] = cur + log(1 + exp(l - cur))
        else
          nd[g] = l + log(1 + exp(cur - l))
        end
      end
    end
    gd = nd
  end
  -- Each term p * x is formed as exp(log p + log |x|), so neither factor underflows alone.
  local mean, var = 0, 0
  for g, l in pairs(gd) do
    local v = traitValue(tr, g, shift)
    if v ~= 0 then
      local t = exp(l + log(abs(v)))
      if v < 0 then t = -t end
      mean = mean + t
    end
  end
  for g, l in pairs(gd) do
    local d = traitValue(tr, g, shift) - mean
    if d ~= 0 then var = var + exp(l + 2 * log(abs(d))) end
  end
  return { mean = mean, variance = var }
end

-- predict(defs, a, b, env) -> the exact offspring distribution of a cross, for a breeding preview:
--   discrete     = { [locus] = { [label] = probability } }
--   genotypes    = { [locus] = { ["a1/a2"] = probability } } (alleles in definition order)
--   quantitative = { [trait] = { mean = m, variance = v } } (env as in express)
--   sex          = { F = 0.5, M = 0.5 } (sexed definitions only)
--   unavailable  = { [trait] = reason } (only when some trait cannot be predicted exactly; see below)
-- Mutation, recombination and the exclusion of impossible genotypes are all included, so it is the
-- distribution cross samples. Nil and a reason when the parents can have no viable offspring.
-- Cost: per single locus up to n^2 outcomes (n <= 64), per linked pair up to (nA * nB)^2 (nA * nB <= 256).
-- A quantitative trait costs one pass per unit, unless the environment can push it into its clamp:
-- then its distinct allele sums are enumerated, and past MAX_SUPPORT that trait alone has no entry in
-- quantitative and is listed in unavailable with the reason; the rest of the preview still comes back.
-- Callers must check unavailable.
function Genetics.predict(defs, a, b, env)
  local c = prepare(defs, "predict")
  local ia = toIndices(c, a, "predict: parent a")
  local ib = toIndices(c, b, "predict: parent b")
  if env ~= nil and type(env) ~= "table" then error("predict: env must be a table or nil", 2) end
  if c.sexed and a.sex == b.sex then return nil, "parents must be of opposite sex" end
  local out = { discrete = {}, genotypes = {}, quantitative = {} }
  if c.sexed then out.sex = { F = 0.5, M = 0.5 } end
  local dists = {}
  for k = 1, #c.units do
    local u = c.units[k]
    local acc, total = unitOffspring(u, ia, ib)
    if not acc then
      return nil, "these parents can have no viable offspring at locus " .. u.a.name .. (u.b and ("/" .. u.b.name) or "")
    end
    for key, pr in pairs(acc) do
      pr = pr / total
      acc[key] = pr
      if u.b then
        local lo, hi = floor(key / PAIR2), key % PAIR2
        addMarginal(out, u.a, floor(lo / PAIR), floor(hi / PAIR), pr)
        addMarginal(out, u.b, lo % PAIR, hi % PAIR, pr)
      else
        addMarginal(out, u.a, floor(key / PAIR), key % PAIR, pr)
      end
    end
    dists[u] = acc
  end
  for t = 1, #c.traits do
    local tr = c.traits[t]
    local q = traitMoments(tr, dists, envShift(tr, env, "predict"))
    if q then
      out.quantitative[tr.name] = q
    else
      out.unavailable = out.unavailable or {}
      out.unavailable[tr.name] = "too many distinct allele sums to predict exactly where the environment can clamp it"
    end
  end
  return out
end

-- serialize(defs, genome) -> a compact printable string, in canonical order:
--   version (1 char) | defs fingerprint (3) | sex "F"/"M" (sexed only) | 2 chars per locus | checksum (2)
-- Each allele is its index (from 0) in the locus's list. 12 loci take 30 characters (31 sexed); the
-- most, 64 sexed loci, take 135.
function Genetics.serialize(defs, genome)
  local c = prepare(defs, "serialize")
  local idx = toIndices(c, genome, "serialize")
  canonicalize(c, idx)
  local fp = c.fingerprint
  local parts = { ENC[Genetics.CODEC_VERSION], ENC[floor(fp / 4096)], ENC[floor(fp / 64) % 64], ENC[fp % 64] }
  if c.sexed then parts[5] = genome.sex end
  for k = 1, 2 * #c.loci do parts[#parts + 1] = ENC[idx[k] - 1] end
  local body = concat(parts)
  local h = checksum(body, #body)
  return body .. ENC[floor(h / 64)] .. ENC[h % 64]
end

-- deserialize(defs, s) -> genome, or nil and a reason. Strict, and never errors: it refuses a damaged
-- string, another codec version, a string written for different gene definitions, an out-of-range
-- allele, an impossible genotype, and any non-canonical order (so each genome has one string).
function Genetics.deserialize(defs, s)
  local c, why = compileCached(defs)
  if not c then return nil, "invalid defs: " .. why end
  if type(s) ~= "string" then return nil, "not a string" end
  local n = #s
  if n < 6 or n > 255 then return nil, "wrong length " .. n end
  if find(s, "[^A-Za-z0-9%-_]") then return nil, "invalid character" end
  if checksum(s, n - 2) ~= DEC[byte(s, n - 1)] * 64 + DEC[byte(s, n)] then return nil, "checksum mismatch: the string is damaged" end
  if DEC[byte(s, 1)] ~= Genetics.CODEC_VERSION then return nil, "unsupported codec version " .. DEC[byte(s, 1)] end
  if DEC[byte(s, 2)] * 4096 + DEC[byte(s, 3)] * 64 + DEC[byte(s, 4)] ~= c.fingerprint then
    return nil, "written for different gene definitions"
  end
  if n ~= c.strLen then return nil, "wrong length " .. n .. " for these gene definitions" end
  local pos, sex = 5, nil
  if c.sexed then
    sex = sub(s, 5, 5)
    if sex ~= "F" and sex ~= "M" then return nil, "invalid sex " .. sex end
    pos = 6
  end
  local idx, canon = {}, {}
  for p = 1, #c.loci do
    local L = c.loci[p]
    local i, j = DEC[byte(s, pos)] + 1, DEC[byte(s, pos + 1)] + 1
    pos = pos + 2
    if i > L.n or j > L.n then return nil, "locus " .. L.name .. ": allele out of range" end
    if not viable(L, i, j) then return nil, "locus " .. L.name .. ": impossible genotype" end
    idx[2 * p - 1], idx[2 * p] = i, j
    canon[2 * p - 1], canon[2 * p] = i, j
  end
  canonicalize(c, canon)
  for k = 1, #idx do
    if canon[k] ~= idx[k] then return nil, "locus " .. c.loci[floor((k + 1) / 2)].name .. ": not in canonical order" end
  end
  return toGenome(c, idx, sex)
end

-- hash(genome) -> an 8-character printable key for dedupe (two polynomial hashes mod 24-bit primes,
-- 48 bits). It reads the genome as stored: every genome the engine returns (newGenome, cross,
-- deserialize) is canonical, so equal genomes, linkage phase included, give equal hashes.
function Genetics.hash(genome)
  if type(genome) ~= "table" then error("hash: genome must be a table", 2) end
  local keys = {}
  for k in pairs(genome) do
    if type(k) ~= "string" then error("hash: genome keys must be strings", 2) end
    keys[#keys + 1] = k
  end
  sort(keys)
  local parts = {}
  for n = 1, #keys do
    local k = keys[n]
    local v = genome[k]
    if type(v) == "table" and type(v[1]) == "string" and type(v[2]) == "string" then
      parts[n] = k .. "=" .. v[1] .. "/" .. v[2]
    elseif type(v) == "string" then
      parts[n] = k .. "=" .. v
    else
      error("hash: " .. k .. " is neither an allele pair nor a sex", 2)
    end
  end
  local text = concat(parts, ";")
  local h1, h2 = polyHash(text, #text, 131, 16777213), polyHash(text, #text, 137, 16777199)
  local out = {}
  for k = 1, 4 do
    out[k], out[k + 4] = ENC[h1 % 64], ENC[h2 % 64]
    h1, h2 = floor(h1 / 64), floor(h2 / 64)
  end
  return concat(out)
end
