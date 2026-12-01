-- Sim/Genetics.lua: the pure, data-driven, two-parent genetics engine.
-- Implements docs/design/owner-forks.md#decided-breeding-2026-12-01 (stub-verified: pure Lua, no WoW API).
-- Every gene definition below is a SAMPLE written for these tests; the engine hard-codes no species
-- or traits. Expected values come from textbook genetics (Mendel's 3:1 and 1:2:1, the 2:1 lethal
-- ratio, Hardy-Weinberg, binomial mean/variance, Morgan's test cross), never from the engine.
local T = ...
local W = dofile("tests/stubs/wow_env.lua")
local env = W.new()
local ns = W.loadAddon(env)
local G = ns.Genetics
local newRng = ns.Motion.newRng

local function copy(t)
  if type(t) ~= "table" then return t end
  local o = {}
  for k, v in pairs(t) do o[k] = copy(v) end
  return o
end

-- T.near alone lets NaN through (NaN comparisons are false), so every number is checked finite first.
local function isFiniteNumber(v) return type(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge end
local function near(actual, expected, eps, msg)
  T.truthy(isFiniteNumber(actual), (msg or "near") .. ": not a finite number: " .. tostring(actual))
  T.truthy(isFiniteNumber(expected) and isFiniteNumber(eps or 1e-9), (msg or "near") .. ": the expectation is not finite")
  T.near(actual, expected, eps, msg)
end

-- One complete-dominance locus and one incomplete-dominance (blend) locus.
local MENDEL = {
  loci = {
    { name = "fin", kind = "discrete", alleles = { "F", "f" }, freq = { F = 0.5, f = 0.5 },
      dominance = { "F", "f" }, labels = { F = "long", f = "short" } },
    { name = "hue", kind = "discrete", alleles = { "R", "W" }, freq = { R = 0.5, W = 0.5 },
      dominance = { { "R", "W" } }, labels = { R = "red", W = "white" }, blends = { { "R", "W", "pink" } } },
  },
}

-- Four additive loci (+ = 1, - = 0) summed into one quantitative trait on [0, 8], plus a food term.
local POLY = { loci = {}, traits = { { name = "size", loci = { "s1", "s2", "s3", "s4" }, min = 0, max = 8, env = { food = 1 } } } }
for i = 1, 4 do
  POLY.loci[i] = { name = "s" .. i, kind = "additive", alleles = { "+", "-" }, effects = { ["+"] = 1, ["-"] = 0 },
    freq = { ["+"] = 0.5, ["-"] = 0.5 } }
end

T.describe("Genetics.validateDefs", function()
  T.it("accepts well-formed definitions", function()
    T.eq(G.validateDefs(copy(MENDEL)), true)
    T.eq(G.validateDefs(copy(POLY)), true)
  end)

  T.it("rejects malformed definitions with a reason naming the problem", function()
    local cases = {
      { "not a table", function() return 42 end, "defs must be a table" },
      { "no loci", function(d) d.loci = {} end, "loci" },
      { "unknown top-level key", function(d) d.locii = {} end, "unknown key" },
      { "duplicate locus", function(d) d.loci[2].name = "fin" end, "duplicate" },
      { "reserved name", function(d) d.loci[1].name = "sex" end, "reserved" },
      { "bad kind", function(d) d.loci[1].kind = "mendelian" end, "kind" },
      { "unknown locus key", function(d) d.loci[1].dominence = d.loci[1].dominance end, "unknown key" },
      { "freq sum", function(d) d.loci[1].freq = { F = 0.6, f = 0.6 } end, "sum" },
      { "negative freq", function(d) d.loci[1].freq = { F = 1.5, f = -0.5 } end, "must be a number" },
      { "NaN freq", function(d) d.loci[1].freq = { F = 0 / 0, f = 1 } end, "must be a number" },
      { "freq of unknown allele", function(d) d.loci[1].freq = { F = 0.5, X = 0.5 } end, "unknown allele" },
      { "duplicate allele", function(d) d.loci[1].alleles = { "F", "F" } end, "duplicate allele" },
      { "bad allele name", function(d) d.loci[1].alleles = { "F", "f/x" } end, "alleles%[2%]" },
      { "dominance misses an allele", function(d) d.loci[1].dominance = { "F" } end, "missing" },
      { "dominance lists an allele twice", function(d) d.loci[1].dominance = { "F", { "F", "f" } } end, "twice" },
      { "blend across ranks", function(d) d.loci[1].blends = { { "F", "f", "mid" } } end, "equally dominant" },
      { "effects on a discrete locus", function(d) d.loci[1].effects = { F = 1, f = 0 } end, "does not apply" },
      { "missing effect", function(d) d.loci = copy(POLY).loci; d.loci[1].effects = { ["+"] = 1 } end, "effect" },
      { "mutation rate", function(d) d.loci[1].mutation = { rate = 1.5 } end, "rate" },
      { "mutation with no target", function(d) d.loci[1].mutation = { rate = 0.1, to = {} } end, "target" },
      { "impossible with unknown allele", function(d) d.loci[1].impossible = { { "F", "Q" } } end, "unknown allele" },
      { "no viable wild genotype", function(d) d.loci[1].freq = { F = 1 }; d.loci[1].impossible = { { "F", "F" } } end, "viable" },
      { "linkage to unknown locus", function(d) d.linkage = { { "fin", "tail", recombination = 0.1 } } end, "unknown locus" },
      { "linkage to itself", function(d) d.linkage = { { "fin", "fin", recombination = 0.1 } } end, "itself" },
      { "recombination above 0.5", function(d) d.linkage = { { "fin", "hue", recombination = 0.6 } } end, "recombination" },
      { "locus in two linkages", function(d)
        d.loci[3] = copy(d.loci[1]); d.loci[3].name = "gill"
        d.linkage = { { "fin", "hue", recombination = 0.1 }, { "fin", "gill", recombination = 0.1 } }
      end, "one linkage" },
      { "trait over a discrete locus", function(d) d.traits = { { name = "size", loci = { "fin" }, min = 0, max = 1 } } end, "additive" },
      { "trait with min >= max", function(d) d.loci = copy(POLY).loci; d.traits = { { name = "size", loci = { "s1" }, min = 2, max = 2 } } end, "min" },
      { "trait that cannot vary", function(d)
        d.loci = copy(POLY).loci; d.loci[1].effects = { ["+"] = 1, ["-"] = 1 }
        d.traits = { { name = "size", loci = { "s1" }, min = 0, max = 1 } }
      end, "vary" },
      { "trait named like a locus", function(d) d.loci = copy(POLY).loci; d.traits = { { name = "s1", loci = { "s2" }, min = 0, max = 1 } } end, "duplicate" },
      { "too many loci", function(d)
        for i = 3, 65 do d.loci[i] = copy(d.loci[1]); d.loci[i].name = "x" .. i end
      end, "64" },
      { "too many alleles", function(d)
        local a, f = {}, {}
        for i = 1, 65 do a[i] = "a" .. i; f["a" .. i] = 1 / 65 end
        d.loci[1].alleles, d.loci[1].freq, d.loci[1].dominance, d.loci[1].labels = a, f, { a }, nil
      end, "64" },
      { "sexed not a boolean", function(d) d.sexed = "yes" end, "sexed" },
      { "linked pair with too many allele combinations", function(d) -- 17 x 17 = 289: predict would cost 289^2
        for i = 1, 2 do
          local a, f = {}, {}
          for k = 1, 17 do a[k] = "a" .. k end
          f.a1, f.a2 = 0.5, 0.5
          d.loci[i] = { name = "l" .. i, kind = "discrete", alleles = a, freq = f, dominance = { a } }
        end
        d.linkage = { { "l1", "l2", recombination = 0.1 } }
      end, "256" },
    }
    for _, case in ipairs(cases) do
      local d = copy(MENDEL)
      local replaced = case[2](d)
      if replaced ~= nil then d = replaced end
      local ok, reason = G.validateDefs(d)
      T.eq(ok, nil, case[1] .. " should be rejected")
      T.truthy(type(reason) == "string" and reason:find(case[3]), case[1] .. ": reason " .. tostring(reason) .. " lacks " .. case[3])
    end
  end)
end)

-- Count unordered genotypes ("a/b", alleles in the order the definition lists them).
local function genotypeKey(defs, locus, pair)
  local order = {}
  for _, l in ipairs(defs.loci) do
    if l.name == locus then for i, a in ipairs(l.alleles) do order[a] = i end end
  end
  local x, y = pair[1], pair[2]
  if order[x] > order[y] then x, y = y, x end
  return x .. "/" .. y
end

-- |observed - p| within 4 standard errors of a proportion over n trials.
local function proportionNear(count, n, p, what)
  T.truthy(n > 0, what .. ": no trials to measure")
  local se = math.sqrt(p * (1 - p) / n)
  local got = count / n
  T.truthy(math.abs(got - p) <= 4 * se + 1e-12,
    string.format("%s: observed %.5f, expected %.5f (4 SE = %.5f, n = %d)", what, got, p, 4 * se, n))
end

local WILD = {
  loci = {
    { name = "fin", kind = "discrete", alleles = { "F", "f" }, freq = { F = 0.8, f = 0.2 }, dominance = { "F", "f" } },
    { name = "yel", kind = "discrete", alleles = { "Y", "y" }, freq = { Y = 0.5, y = 0.5 }, dominance = { "Y", "y" },
      impossible = { { "Y", "Y" } } },
  },
}

T.describe("Genetics.newGenome", function()
  local N, counts = 20000, nil
  local function wildCounts()
    if counts then return counts end
    counts = { fin = {}, yel = {} }
    local rng = newRng(101)
    for _ = 1, N do
      local g = G.newGenome(WILD, rng)
      for _, locus in ipairs({ "fin", "yel" }) do
        local k = genotypeKey(WILD, locus, g[locus])
        counts[locus][k] = (counts[locus][k] or 0) + 1
      end
    end
    return counts
  end

  T.it("draws wild genotypes in Hardy-Weinberg proportions (p^2 : 2pq : q^2)", function()
    wildCounts()
    proportionNear(counts.fin["F/F"] or 0, N, 0.64, "F/F")
    proportionNear(counts.fin["F/f"] or 0, N, 0.32, "F/f")
    proportionNear(counts.fin["f/f"] or 0, N, 0.04, "f/f")
  end)

  T.it("re-rolls a genotype the definition marks impossible (2:1 among the rest)", function()
    wildCounts()
    T.eq(counts.yel["Y/Y"], nil, "an impossible Y/Y was produced")
    proportionNear(counts.yel["Y/y"] or 0, N, 2 / 3, "Y/y")
    proportionNear(counts.yel["y/y"] or 0, N, 1 / 3, "y/y")
  end)

  T.it("maps every locus to a pair of the locus's alleles, with no sex unless sexed", function()
    local g = G.newGenome(MENDEL, newRng(5))
    T.eq(type(g.fin), "table")
    T.truthy((g.fin[1] == "F" or g.fin[1] == "f") and (g.fin[2] == "F" or g.fin[2] == "f"), "fin alleles")
    T.truthy((g.hue[1] == "R" or g.hue[1] == "W") and (g.hue[2] == "R" or g.hue[2] == "W"), "hue alleles")
    T.eq(g.sex, nil)
  end)

  T.it("lets opts.freq override a locus's wild frequencies (e.g. per zone)", function()
    local rng2 = newRng(7)
    for _ = 1, 200 do
      local g = G.newGenome(MENDEL, rng2, { freq = { fin = { f = 1 } } })
      T.eq(genotypeKey(MENDEL, "fin", g.fin), "f/f")
    end
  end)

  T.it("refuses bad arguments loudly (programmer errors)", function()
    T.raises(function() G.newGenome(MENDEL, nil) end, "rng must be a function", "no rng")
    T.raises(function() G.newGenome({ loci = {} }, newRng(1)) end, "invalid defs", "bad defs")
    T.raises(function() G.newGenome(MENDEL, newRng(1), { freq = { gill = { F = 1 } } }) end, "unknown locus", "freq for an unknown locus")
    T.raises(function() G.newGenome(MENDEL, newRng(1), { freq = { fin = { F = 0.5 } } }) end, "sum", "freq not summing to 1")
    T.raises(function() G.newGenome(WILD, newRng(1), { freq = { yel = { Y = 1 } } }) end, "viable", "freq with no viable genotype")
    T.raises(function() G.newGenome(MENDEL, newRng(1), { colour = "red" }) end, "unknown", "unknown option")
  end)
end)

-- A dominance chain with a tie (g = p, blending to opaline) and a fully co-dominant locus.
local MORPH = {
  loci = {
    { name = "morph", kind = "discrete", alleles = { "W", "g", "p", "s" }, freq = { W = 1 },
      dominance = { "W", { "g", "p" }, "s" }, labels = { W = "wild", g = "gilded", p = "pale", s = "sport" },
      blends = { { "g", "p", "opaline" } } },
    { name = "temper", kind = "discrete", alleles = { "calm", "bold", "shy" }, freq = { calm = 1 },
      dominance = { { "calm", "bold", "shy" } } },
  },
}

T.describe("Genetics.express", function()
  local function morph(a, b) return G.express(MORPH, { morph = { a, b }, temper = { "calm", "calm" } }).morph end
  local function temper(a, b) return G.express(MORPH, { morph = { "W", "W" }, temper = { a, b } }).temper end

  T.it("shows the more dominant allele's label (complete dominance)", function()
    T.eq(morph("W", "s"), "wild")
    T.eq(morph("s", "g"), "gilded")
    T.eq(morph("p", "W"), "wild")
  end)

  T.it("shows a homozygous recessive allele", function()
    T.eq(morph("s", "s"), "sport")
  end)

  T.it("shows the blend for two tied alleles, in either order", function()
    T.eq(morph("g", "p"), "opaline")
    T.eq(morph("p", "g"), "opaline")
  end)

  T.it("shows both labels for a tie with no blend (co-dominance), in definition order", function()
    T.eq(temper("bold", "calm"), "calm+bold")
    T.eq(temper("shy", "bold"), "bold+shy")
    T.eq(temper("shy", "shy"), "shy")
  end)

  T.it("maps a polygenic sum onto [min, max] and adds the environment term, clamped", function()
    local g = { s1 = { "+", "+" }, s2 = { "+", "-" }, s3 = { "-", "-" }, s4 = { "+", "+" } } -- 5 plus alleles
    near(G.express(POLY, g).size, 5)
    near(G.express(POLY, g, { food = 1.5 }).size, 6.5)
    near(G.express(POLY, g, { food = 5 }).size, 8)
    near(G.express(POLY, g, { food = -10 }).size, 0)
    local weighted = copy(POLY)
    weighted.traits[1].env = { food = 0.5, light = -2 } -- 5 + 0.5 * 3 - 2 * 0.25 = 6
    near(G.express(weighted, g, { food = 3, light = 0.25 }).size, 6)
  end)

  T.it("rescales the sum by the lowest and highest sums the alleles allow", function()
    local defs = copy(POLY)
    defs.traits[1].min, defs.traits[1].max = 1, 3 -- G in [0, 8] maps onto [1, 3]
    local g = { s1 = { "+", "+" }, s2 = { "+", "-" }, s3 = { "-", "-" }, s4 = { "-", "-" } } -- G = 3
    near(G.express(defs, g).size, 1.75)
    local shifted = copy(POLY) -- effects + = 3, - = 1: G in [8, 24]
    for i = 1, 4 do shifted.loci[i].effects = { ["+"] = 3, ["-"] = 1 } end
    local h = { s1 = { "+", "+" }, s2 = { "+", "-" }, s3 = { "-", "-" }, s4 = { "-", "-" } } -- G = 14
    near(G.express(shifted, h).size, 3) -- 8 * (14 - 8) / (24 - 8)
  end)

  T.it("refuses a malformed genome or environment loudly", function()
    T.raises(function() G.express(MORPH, { morph = { "W", "W" } }) end, "temper", "missing locus")
    T.raises(function() G.express(MORPH, { morph = { "W", "X" }, temper = { "calm", "calm" } }) end, "morph", "unknown allele")
    T.raises(function() G.express(WILD, { fin = { "F", "F" }, yel = { "Y", "Y" } }) end, "impossible", "impossible genotype")
    T.raises(function() G.express(POLY, { s1 = { "+", "+" }, s2 = { "+", "+" }, s3 = { "+", "+" }, s4 = { "+", "+" } }, { food = "lots" }) end, "food", "non-numeric env")
  end)
end)

T.describe("Genetics.cross: Mendelian segregation", function()
  local N, samples = 20000, nil
  local A = { fin = { "F", "f" }, hue = { "R", "W" } }
  local B = { fin = { "f", "F" }, hue = { "W", "R" } } -- any pair order is accepted
  local function mendelSamples()
    if samples then return samples end
    samples = { fin = {}, hue = {}, finGeno = {} }
    local rng = newRng(2024)
    for _ = 1, N do
      local child = G.cross(MENDEL, A, B, rng)
      local ph = G.express(MENDEL, child)
      samples.fin[ph.fin] = (samples.fin[ph.fin] or 0) + 1
      samples.hue[ph.hue] = (samples.hue[ph.hue] or 0) + 1
      local k = genotypeKey(MENDEL, "fin", child.fin)
      samples.finGeno[k] = (samples.finGeno[k] or 0) + 1
    end
    return samples
  end

  T.it("gives Mendel's 3:1 phenotype ratio for Ff x Ff (complete dominance)", function()
    local s = mendelSamples()
    proportionNear(s.fin.long or 0, N, 0.75, "long")
    proportionNear(s.fin.short or 0, N, 0.25, "short")
  end)

  T.it("gives the 1:2:1 genotype ratio for Ff x Ff", function()
    local s = mendelSamples()
    proportionNear(s.finGeno["F/F"] or 0, N, 0.25, "F/F")
    proportionNear(s.finGeno["F/f"] or 0, N, 0.5, "F/f")
    proportionNear(s.finGeno["f/f"] or 0, N, 0.25, "f/f")
  end)

  T.it("gives a 1:2:1 phenotype ratio for RW x RW under incomplete dominance (red : pink : white)", function()
    local s = mendelSamples()
    proportionNear(s.hue.red or 0, N, 0.25, "red")
    proportionNear(s.hue.pink or 0, N, 0.5, "pink")
    proportionNear(s.hue.white or 0, N, 0.25, "white")
  end)

  T.it("refuses bad arguments loudly", function()
    T.raises(function() G.cross(MENDEL, A, nil, newRng(1)) end, "parent b", "no parent b")
    T.raises(function() G.cross(MENDEL, { fin = { "F", "F" } }, B, newRng(1)) end, "parent a", "parent a missing a locus")
    T.raises(function() G.cross(MENDEL, A, B, nil) end, "rng must be a function", "no rng")
  end)
end)

T.describe("Genetics.cross: polygenic traits", function()
  T.it("gives the binomial mean 4 and variance 2 for four heterozygous additive loci (G ~ Bin(8, 1/2))", function()
    local het = { s1 = { "+", "-" }, s2 = { "-", "+" }, s3 = { "+", "-" }, s4 = { "+", "-" } }
    local rng = newRng(77)
    local n, sum, sumsq = 20000, 0, 0
    for _ = 1, n do
      local v = G.express(POLY, G.cross(POLY, het, het, rng)).size
      sum, sumsq = sum + v, sumsq + v * v
    end
    local mean = sum / n
    near(mean, 4, 4 * math.sqrt(2 / n), "mean (4 SE)")
    -- 4 SE of a sample variance: sqrt((mu4 - sigma^4) / n), with mu4 = 11 for Bin(8, 1/2).
    near(sumsq / n - mean * mean, 2, 4 * math.sqrt((11 - 4) / n), "variance (4 SE)")
  end)
end)

-- s has wild frequency 0: only mutation can introduce it. eye's table targets only e.
local MUT = {
  loci = {
    { name = "morph", kind = "discrete", alleles = { "W", "g", "p", "s" }, freq = { W = 1 },
      dominance = { "W", "g", "p", "s" }, mutation = { rate = 0.05, to = { g = 2, p = 1, s = 1 } } },
    { name = "eye", kind = "discrete", alleles = { "E", "e" }, freq = { E = 1 }, dominance = { "E", "e" },
      mutation = { rate = 0.3, to = { e = 1 } } },
  },
}

T.describe("Genetics.cross: mutation", function()
  local N, tally = 20000, nil
  local function mutationTally()
    if tally then return tally end
    tally = { morph = {}, eye = {} }
    local wild = { morph = { "W", "W" }, eye = { "E", "E" } }
    local rng = newRng(31337)
    for _ = 1, N do
      local child = G.cross(MUT, wild, wild, rng)
      for _, locus in ipairs({ "morph", "eye" }) do
        for i = 1, 2 do
          local a = child[locus][i]
          tally[locus][a] = (tally[locus][a] or 0) + 1
        end
      end
    end
    return tally
  end

  T.it("mutates each transmitted allele copy at the locus's rate", function()
    local t = mutationTally()
    proportionNear(2 * N - (t.morph.W or 0), 2 * N, 0.05, "morph mutants per copy")
    proportionNear(t.eye.e or 0, 2 * N, 0.3, "eye mutants per copy")
  end)

  T.it("draws the new allele from the mutation table's weights (g:p:s = 2:1:1)", function()
    local t = mutationTally()
    local mutants = (t.morph.g or 0) + (t.morph.p or 0) + (t.morph.s or 0)
    proportionNear(t.morph.g or 0, mutants, 0.5, "g among mutants")
    proportionNear(t.morph.p or 0, mutants, 0.25, "p among mutants")
    proportionNear(t.morph.s or 0, mutants, 0.25, "s among mutants (a rare allele with wild frequency 0)")
  end)

  T.it("leaves the current allele out of the table: g/g still shows mutants at the full rate", function()
    local rng, n, mutants = newRng(10), 20000, 0
    local gg = { morph = { "g", "g" }, eye = { "E", "E" } }
    for _ = 1, n do
      local child = G.cross(MUT, gg, gg, rng)
      for i = 1, 2 do
        if child.morph[i] ~= "g" then mutants = mutants + 1 end
      end
    end
    proportionNear(mutants, 2 * n, 0.05, "g copies that changed")
  end)

  T.it("never mutates a copy whose table has no other allele", function()
    local rng = newRng(9)
    local ee = { morph = { "W", "W" }, eye = { "e", "e" } }
    for _ = 1, 2000 do
      local child = G.cross(MUT, ee, ee, rng)
      T.eq(child.eye[1] .. child.eye[2], "ee")
    end
  end)
end)

-- Two linked loci. In a linked pair, element 1 of each locus's pair lies on one chromosome and
-- element 2 on the other, so { A = { "A", "a" }, B = { "B", "b" } } is the haplotypes AB and ab.
local function linkDefs(r)
  return {
    loci = {
      { name = "A", kind = "discrete", alleles = { "A", "a" }, freq = { A = 0.5, a = 0.5 }, dominance = { "A", "a" } },
      { name = "B", kind = "discrete", alleles = { "B", "b" }, freq = { B = 0.5, b = 0.5 }, dominance = { "B", "b" } },
    },
    linkage = { { "A", "B", recombination = r } },
  }
end

-- Morgan's test cross: parent x ab/ab; returns the share of offspring showing phenotype pair (pa, pb)
-- or (pa2, pb2).
local function testCross(r, parent, classes, n, seed)
  local defs, rng, hits = linkDefs(r), newRng(seed), 0
  local tester = { A = { "a", "a" }, B = { "b", "b" } }
  for _ = 1, n do
    local ph = G.express(defs, G.cross(defs, parent, tester, rng))
    local key = ph.A .. ph.B
    if key == classes[1] or key == classes[2] then hits = hits + 1 end
  end
  return hits
end

T.describe("Genetics.cross: linkage", function()
  local coupling = { A = { "A", "a" }, B = { "B", "b" } } -- AB / ab
  local repulsion = { A = { "A", "a" }, B = { "b", "B" } } -- Ab / aB

  T.it("recombines linked loci at the recombination fraction (test cross, r = 0.1)", function()
    proportionNear(testCross(0.1, coupling, { "Ab", "aB" }, 20000, 4), 20000, 0.1, "recombinants")
  end)

  T.it("follows the parent's phase: a repulsion parent's recombinants are AB and ab", function()
    proportionNear(testCross(0.1, repulsion, { "AB", "ab" }, 20000, 8), 20000, 0.1, "recombinants")
  end)

  T.it("assorts independently at r = 0.5 and never recombines at r = 0", function()
    proportionNear(testCross(0.5, coupling, { "Ab", "aB" }, 20000, 15), 20000, 0.5, "recombinants at 0.5")
    T.eq(testCross(0, coupling, { "Ab", "aB" }, 2000, 16), 0, "recombinants at 0")
  end)
end)

-- Only a mutant child (carrying m) is viable when {x,y} meets {z,w}: every unmutated pairing is impossible.
local function mutantOnly(rate)
  return {
    loci = {
      { name = "odd", kind = "discrete", alleles = { "x", "y", "z", "w", "m" },
        freq = { x = 0.25, y = 0.25, z = 0.25, w = 0.25 }, dominance = { { "x", "y", "z", "w", "m" } },
        impossible = { { "x", "z" }, { "x", "w" }, { "y", "z" }, { "y", "w" } },
        mutation = { rate = rate, to = { m = 1 } } },
    },
  }
end

T.describe("Genetics.cross: impossible genotypes are re-rolled, never born", function()
  T.it("gives the 2:1 lethal-allele ratio for Yy x Yy and never Y/Y", function()
    local rng, n, counts = newRng(55), 20000, {}
    local Yy = { fin = { "F", "F" }, yel = { "Y", "y" } }
    for _ = 1, n do
      local k = genotypeKey(WILD, "yel", G.cross(WILD, Yy, Yy, rng).yel)
      counts[k] = (counts[k] or 0) + 1
    end
    T.eq(counts["Y/Y"], nil, "an impossible Y/Y was born")
    proportionNear(counts["Y/y"] or 0, n, 2 / 3, "Y/y")
  end)

  T.it("re-rolls a linked pair as a whole, so excluding bb shifts the linked locus to (2 - r) / 3", function()
    -- P1 = AB/ab, P2 = aB/ab, r = 0.1, bb impossible. P(A_ | viable) = ((1-r)/2 + r/4) / (3/4) = (2 - r) / 3.
    local defs = linkDefs(0.1)
    defs.loci[2].impossible = { { "b", "b" } }
    local p1 = { A = { "A", "a" }, B = { "B", "b" } }
    local p2 = { A = { "a", "a" }, B = { "B", "b" } }
    local rng, n, hits = newRng(66), 20000, 0
    for _ = 1, n do
      if G.express(defs, G.cross(defs, p1, p2, rng)).A == "A" then hits = hits + 1 end
    end
    proportionNear(hits, n, (2 - 0.1) / 3, "A_ among viable offspring")
  end)

  T.it("returns nil and a reason when the parents can have no viable offspring", function()
    local defs = mutantOnly(0)
    local child, reason = G.cross(defs, { odd = { "x", "y" } }, { odd = { "z", "w" } }, newRng(3))
    T.eq(child, nil)
    T.truthy(type(reason) == "string" and reason:find("odd"), "reason names the locus: " .. tostring(reason))
  end)

  T.it("still samples the exact viable distribution when re-rolls keep failing (only mutants survive)", function()
    -- rate 0.01: viable iff a copy mutates to m. P(the other allele came from {x,y}) = 0.0099 / 0.0199.
    local defs, rng, n, fromA = mutantOnly(0.01), newRng(77), 5000, 0
    local a, b = { odd = { "x", "y" } }, { odd = { "z", "w" } }
    for _ = 1, n do
      local child = G.cross(defs, a, b, rng)
      local o = child.odd
      T.truthy(o[1] == "m" or o[2] == "m", "a non-mutant child was born")
      if o[1] == "x" or o[1] == "y" or o[2] == "x" or o[2] == "y" then fromA = fromA + 1 end
    end
    proportionNear(fromA, n, 0.0099 / 0.0199, "children keeping an allele of parent a")
  end)
end)

-- Every key of want matches got within eps, and got has nothing else of weight.
local function distNear(got, want, eps, what)
  T.truthy(type(got) == "table", what .. ": no distribution")
  if type(got) ~= "table" then return end
  for k, p in pairs(want) do near(got[k] or 0, p, eps, what .. " " .. k) end
  for k, p in pairs(got) do
    if want[k] == nil then near(p, 0, eps, what .. " has unexpected " .. k) end
  end
end

T.describe("Genetics.predict: exact offspring distributions", function()
  local EXACT = 1e-12
  local A = { fin = { "F", "f" }, hue = { "R", "W" } }

  T.it("gives Mendel's exact 3:1 phenotypes and 1:2:1 genotypes", function()
    local p = G.predict(MENDEL, A, A)
    distNear(p.discrete.fin, { long = 0.75, short = 0.25 }, EXACT, "fin")
    distNear(p.genotypes.fin, { ["F/F"] = 0.25, ["F/f"] = 0.5, ["f/f"] = 0.25 }, EXACT, "fin genotypes")
  end)

  T.it("gives the exact 1:2:1 for a blend (red : pink : white)", function()
    distNear(G.predict(MENDEL, A, A).discrete.hue, { red = 0.25, pink = 0.5, white = 0.25 }, EXACT, "hue")
  end)

  T.it("excludes an impossible genotype exactly (2:1 for Yy x Yy)", function()
    local Yy = { fin = { "F", "F" }, yel = { "Y", "y" } }
    distNear(G.predict(WILD, Yy, Yy).genotypes.yel, { ["Y/y"] = 2 / 3, ["y/y"] = 1 / 3 }, EXACT, "yel")
  end)

  T.it("includes mutation exactly (W/W x W/W at rate 0.1: 0.81 : 0.18 : 0.01)", function()
    local defs = { loci = { { name = "morph", kind = "discrete", alleles = { "W", "g" }, freq = { W = 1 },
      dominance = { "W", "g" }, mutation = { rate = 0.1, to = { g = 1 } } } } }
    local ww = { morph = { "W", "W" } }
    distNear(G.predict(defs, ww, ww).genotypes.morph, { ["W/W"] = 0.81, ["W/g"] = 0.18, ["g/g"] = 0.01 }, EXACT, "morph")
  end)

  T.it("conditions a linked pair jointly: excluding bb puts A_ at (2 - r) / 3", function()
    local defs = linkDefs(0.1)
    defs.loci[2].impossible = { { "b", "b" } }
    local p = G.predict(defs, { A = { "A", "a" }, B = { "B", "b" } }, { A = { "a", "a" }, B = { "B", "b" } })
    distNear(p.discrete.A, { A = (2 - 0.1) / 3, a = (1 + 0.1) / 3 }, EXACT, "A")
  end)

  T.it("gives the exact binomial mean 4 and variance 2 of a polygenic trait", function()
    local het = { s1 = { "+", "-" }, s2 = { "+", "-" }, s3 = { "+", "-" }, s4 = { "+", "-" } }
    local q = G.predict(POLY, het, het).quantitative.size
    near(q.mean, 4, EXACT, "mean")
    near(q.variance, 2, EXACT, "variance")
    -- Mixed: s1 +/+ x +/+ always adds 2; s2 and s4 het x het add 1 +/- (variance 1/2 each); s3 adds 0.
    local mixed = { s1 = { "+", "+" }, s2 = { "+", "-" }, s3 = { "-", "-" }, s4 = { "-", "+" } }
    local m = G.predict(POLY, mixed, mixed).quantitative.size
    near(m.mean, 4, EXACT, "mixed mean")
    near(m.variance, 1, EXACT, "mixed variance")
  end)

  T.it("includes the environment term and the clamp: E[min(G + 1, 8)] and its variance", function()
    -- G ~ Bin(8, 1/2); only G = 8 clamps (9 -> 8): mean 5 - 1/256; E[V^2] = 27 - 17/256.
    local het = { s1 = { "+", "-" }, s2 = { "+", "-" }, s3 = { "+", "-" }, s4 = { "+", "-" } }
    local q = G.predict(POLY, het, het, { food = 1 }).quantitative.size
    near(q.mean, 4.99609375, EXACT, "mean")
    near(q.variance, 1.9726409912109375, EXACT, "variance")
  end)

  T.it("returns nil and a reason when the parents can have no viable offspring", function()
    local p, reason = G.predict(mutantOnly(0), { odd = { "x", "y" } }, { odd = { "z", "w" } })
    T.eq(p, nil)
    T.truthy(type(reason) == "string" and reason:find("odd"), "reason: " .. tostring(reason))
  end)
end)

-- Every feature at once: a dominance chain with a blend, an impossible genotype, mutation (with a
-- rare allele), two linked pairs, and a polygenic trait with an environment term.
local COMPLEX = {
  loci = {
    { name = "morph", kind = "discrete", alleles = { "W", "g", "p", "s" }, freq = { W = 0.7, g = 0.1, p = 0.1, s = 0.1 },
      dominance = { "W", { "g", "p" }, "s" }, blends = { { "g", "p", "opaline" } }, impossible = { { "s", "s" } },
      mutation = { rate = 0.03, to = { g = 1, p = 1, s = 2 } } },
    { name = "tail", kind = "discrete", alleles = { "T", "t" }, freq = { T = 0.5, t = 0.5 }, dominance = { "T", "t" },
      impossible = { { "t", "t" } } },
    { name = "z1", kind = "additive", alleles = { "+", "-", "L" }, freq = { ["+"] = 0.5, ["-"] = 0.5 },
      effects = { ["+"] = 1, ["-"] = 0, L = 3 }, mutation = { rate = 0.02, to = { ["+"] = 1, ["-"] = 1, L = 1 } } },
    { name = "z2", kind = "additive", alleles = { "+", "-" }, freq = { ["+"] = 0.5, ["-"] = 0.5 }, effects = { ["+"] = 1, ["-"] = 0 } },
    { name = "z3", kind = "additive", alleles = { "+", "-" }, freq = { ["+"] = 0.5, ["-"] = 0.5 }, effects = { ["+"] = 0.5, ["-"] = 0 },
      mutation = { rate = 0.05 } }, -- an unlinked mutating locus
  },
  traits = { { name = "size", loci = { "z1", "z2", "z3" }, min = 0, max = 10, env = { food = 0.5 } } },
  linkage = { { "morph", "tail", recombination = 0.15 }, { "z1", "z2", recombination = 0.3 } },
}

T.describe("Genetics.predict agrees with cross", function()
  T.it("matches empirical cross() frequencies, means and variances over 20k crosses", function()
    -- a is homozygous at z3, the unlinked mutating locus, so its mutation shows (a heterozygote hides it).
    local a = { morph = { "g", "s" }, tail = { "T", "t" }, z1 = { "+", "-" }, z2 = { "-", "+" }, z3 = { "+", "+" } }
    local b = { morph = { "p", "W" }, tail = { "t", "T" }, z1 = { "L", "-" }, z2 = { "+", "+" }, z3 = { "+", "-" } }
    local envT = { food = 1 }
    local p = G.predict(COMPLEX, a, b, envT)
    local n, rng = 20000, newRng(4242)
    local plain = G.predict(COMPLEX, a, b) -- no environment term: the moments add, nothing is enumerated
    local seen, geno, sum, sumsq, values, psum, psumsq, pvalues = {}, {}, 0, 0, {}, 0, 0, {}
    for i = 1, n do
      local child = G.cross(COMPLEX, a, b, rng)
      local ph = G.express(COMPLEX, child, envT)
      for _, locus in ipairs({ "morph", "tail" }) do
        seen[locus] = seen[locus] or {}
        seen[locus][ph[locus]] = (seen[locus][ph[locus]] or 0) + 1
      end
      for _, locus in ipairs({ "morph", "tail", "z1", "z2", "z3" }) do
        local k = genotypeKey(COMPLEX, locus, child[locus])
        geno[locus] = geno[locus] or {}
        geno[locus][k] = (geno[locus][k] or 0) + 1
      end
      values[i] = ph.size
      sum, sumsq = sum + ph.size, sumsq + ph.size * ph.size
      local v = G.express(COMPLEX, child).size
      pvalues[i], psum, psumsq = v, psum + v, psumsq + v * v
    end
    -- Proportions within 4 SE, plus 3 counts of slack for very rare (mutation-only) classes.
    local function agree(observed, predicted, what)
      for k, pr in pairs(predicted) do
        local got, se = (observed[k] or 0) / n, math.sqrt(pr * (1 - pr) / n)
        T.truthy(math.abs(got - pr) <= 4 * se + 3 / n, string.format("%s %s: observed %.5f, predicted %.5f", what, k, got, pr))
      end
      for k, count in pairs(observed) do
        T.truthy(predicted[k] and predicted[k] > 0, what .. " " .. k .. " was observed " .. count .. " times but predicted impossible")
      end
    end
    agree(seen.morph, p.discrete.morph, "morph")
    agree(seen.tail, p.discrete.tail, "tail")
    for locus, observed in pairs(geno) do agree(observed, p.genotypes[locus], locus .. " genotype") end
    local mean = sum / n
    local var = sumsq / n - mean * mean
    local m4 = 0
    for i = 1, n do m4 = m4 + (values[i] - mean) ^ 4 end
    m4 = m4 / n
    local q = p.quantitative.size
    near(mean, q.mean, 4 * math.sqrt(q.variance / n), "size mean")
    near(var, q.variance, 4 * math.sqrt((m4 - var * var) / n), "size variance")
    local pmean, pm4 = psum / n, 0
    local pvar = psumsq / n - pmean * pmean
    for i = 1, n do pm4 = pm4 + (pvalues[i] - pmean) ^ 4 end
    pm4 = pm4 / n
    local pq = plain.quantitative.size
    near(pmean, pq.mean, 4 * math.sqrt(pq.variance / n), "size mean without env")
    near(pvar, pq.variance, 4 * math.sqrt((pm4 - pvar * pvar) / n), "size variance without env")
  end)
end)

local SEXED = copy(MENDEL)
SEXED.sexed = true

T.describe("Genetics: the sexed option", function()
  T.it("gives every genome a sex, about 1:1, unless opts.sex chooses it", function()
    local rng, n, females = newRng(12), 4000, 0
    for _ = 1, n do
      local s = G.newGenome(SEXED, rng).sex
      T.truthy(s == "F" or s == "M", "sex " .. tostring(s))
      if s == "F" then females = females + 1 end
    end
    proportionNear(females, n, 0.5, "females")
    for _ = 1, 20 do T.eq(G.newGenome(SEXED, rng, { sex = "M" }).sex, "M") end
  end)

  T.it("breeds only a female with a male, giving about 1:1 offspring", function()
    local rng = newRng(13)
    local f = G.newGenome(SEXED, rng, { sex = "F" })
    local m = G.newGenome(SEXED, rng, { sex = "M" })
    local child, reason = G.cross(SEXED, f, G.newGenome(SEXED, rng, { sex = "F" }), rng)
    T.eq(child, nil, "two females bred")
    T.truthy(type(reason) == "string" and reason:find("sex"), "reason: " .. tostring(reason))
    local n, females = 4000, 0
    for _ = 1, n do
      if G.cross(SEXED, f, m, rng).sex == "F" then females = females + 1 end
    end
    proportionNear(females, n, 0.5, "female offspring")
  end)

  T.it("predicts the sex ratio and refuses same-sex parents", function()
    local rng = newRng(14)
    local f = G.newGenome(SEXED, rng, { sex = "F" })
    local m = G.newGenome(SEXED, rng, { sex = "M" })
    distNear(G.predict(SEXED, m, f).sex, { F = 0.5, M = 0.5 }, 1e-12, "sex")
    T.eq(G.predict(SEXED, m, m), nil, "two males predicted")
    T.eq(G.predict(MENDEL, G.newGenome(MENDEL, rng), G.newGenome(MENDEL, rng)).sex, nil, "unsexed prediction has a sex")
  end)

  T.it("shows sex in the phenotype and requires it on a sexed genome", function()
    T.eq(G.express(SEXED, { fin = { "F", "f" }, hue = { "R", "R" }, sex = "F" }).sex, "F")
    T.raises(function() G.express(SEXED, { fin = { "F", "f" }, hue = { "R", "R" } }) end, "sex", "sexed genome without a sex")
    T.raises(function() G.newGenome(SEXED, newRng(1), { sex = "X" }) end, "sex", "opts.sex X")
    T.raises(function() G.newGenome(MENDEL, newRng(1), { sex = "F" }) end, "sex", "opts.sex on an unsexed definition")
  end)
end)

-- Twelve loci: eight discrete (5 alleles, a tie, an impossible d/d, mutation) and four additive (one
-- quantitative trait), with two linked pairs.
local TWELVE = { loci = {}, traits = { { name = "bulk", loci = { "q1", "q2", "q3", "q4" }, min = 1, max = 5 } },
  linkage = { { "d1", "d2", recombination = 0.2 }, { "q1", "q2", recombination = 0.1 } } }
for i = 1, 8 do
  TWELVE.loci[i] = { name = "d" .. i, kind = "discrete", alleles = { "A", "b", "c", "d", "e" },
    freq = { A = 0.4, b = 0.3, c = 0.2, d = 0.1 }, dominance = { "A", { "b", "c" }, "d", "e" },
    impossible = { { "d", "d" } }, mutation = { rate = 0.05 } }
end
for i = 1, 4 do
  TWELVE.loci[8 + i] = { name = "q" .. i, kind = "additive", alleles = { "+", "-", "L" },
    freq = { ["+"] = 0.5, ["-"] = 0.5 }, effects = { ["+"] = 1, ["-"] = 0, L = 2 }, mutation = { rate = 0.05 } }
end
local TWELVE_SEXED = copy(TWELVE)
TWELVE_SEXED.sexed = true

-- Genomes from both sources: wild draws and their crosses (so mutants and recombinants appear).
local function sampleGenomes(defs, n, seed)
  local rng, out = newRng(seed), {}
  for i = 1, n do
    if i <= 2 or i % 2 == 0 then
      out[i] = G.newGenome(defs, rng, defs.sexed and { sex = (i % 4 < 2) and "F" or "M" } or nil)
    else
      local a, b = out[i - 1], out[i - 2]
      out[i] = (defs.sexed and a.sex == b.sex) and G.newGenome(defs, rng) or G.cross(defs, a, b, rng)
    end
  end
  return out
end

T.describe("Genetics.serialize / deserialize", function()
  T.it("round-trips genomes exactly, sexed or not", function()
    for _, defs in ipairs({ TWELVE, TWELVE_SEXED }) do
      for _, g in ipairs(sampleGenomes(defs, 400, 21)) do
        local s = G.serialize(defs, g)
        local back, reason = G.deserialize(defs, s)
        T.truthy(back, "deserialize refused its own string " .. s .. ": " .. tostring(reason))
        T.deepEq(back, g, "round trip of " .. s)
      end
    end
  end)

  T.it("is under 64 bytes for 12 loci and uses only letters, digits, - and _", function()
    for _, defs in ipairs({ TWELVE, TWELVE_SEXED }) do
      for _, g in ipairs(sampleGenomes(defs, 100, 22)) do
        local s = G.serialize(defs, g)
        T.truthy(#s < 64, "length " .. #s)
        T.truthy(s:find("^[A-Za-z0-9%-_]+$"), "unsafe character in " .. s)
      end
    end
  end)

  T.it("writes a hand-written pair in canonical order, so equal genomes give equal strings", function()
    local g1 = { fin = { "f", "F" }, hue = { "W", "R" } }
    local g2 = { fin = { "F", "f" }, hue = { "R", "W" } }
    T.eq(G.serialize(MENDEL, g1), G.serialize(MENDEL, g2))
    T.deepEq(G.deserialize(MENDEL, G.serialize(MENDEL, g1)), g2)
  end)
end)

local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_" -- the documented alphabet

-- Tries all 4096 two-character checksum suffixes on body. Returns how many strings were accepted,
-- and the reasons of those refused for something other than the checksum.
local function forge(defs, body)
  local accepted, past = 0, {}
  for x = 1, 64 do
    for y = 1, 64 do
      local g, reason = G.deserialize(defs, body .. B64:sub(x, x) .. B64:sub(y, y))
      if g then accepted = accepted + 1 elseif not reason:find("checksum") then past[#past + 1] = reason end
    end
  end
  return accepted, past
end

-- A TWELVE genome with a known heterozygous unlinked locus d3 = A/b, and its string's body (no checksum).
local function knownBody(defs)
  local g = sampleGenomes(defs, 1, 5)[1]
  g.d3 = { "A", "b" }
  local s = G.serialize(defs, g)
  -- Documented layout: version (1) | fingerprint (3) | sex (sexed only) | 2 per locus | checksum (2).
  return s:sub(1, -3), (defs.sexed and 6 or 5) + 2 * 2 -- body, and where d3's two characters start
end

local function replaceAt(s, at, text) return s:sub(1, at - 1) .. text .. s:sub(at + #text) end

T.describe("Genetics.deserialize: strict, and never errors", function()
  T.it("accepts exactly one checksum for an intact body (so forging reaches the deeper checks)", function()
    local body = knownBody(TWELVE)
    local accepted, past = forge(TWELVE, body)
    T.eq(accepted, 1)
    T.eq(#past, 0)
  end)

  T.it("refuses every single-character change of a valid string", function()
    local s = G.serialize(TWELVE, sampleGenomes(TWELVE, 1, 6)[1])
    for at = 1, #s do
      for x = 1, 64 do
        local ch = B64:sub(x, x)
        if ch ~= s:sub(at, at) then
          T.eq(G.deserialize(TWELVE, replaceAt(s, at, ch)), nil, "accepted a change at " .. at)
        end
      end
    end
  end)

  T.it("refuses a malformed payload even when its checksum matches", function()
    local body, d3 = knownBody(TWELVE)
    local cases = {
      { "allele out of range", replaceAt(body, d3, "FA"), "range" },     -- index 5 of 5 alleles (0-based)
      { "impossible genotype", replaceAt(body, d3, "DD"), "impossible" }, -- d/d
      { "non-canonical order", replaceAt(body, d3, "BA"), "canonical" },  -- b/A instead of A/b
      { "codec version", replaceAt(body, 1, "C"), "version" },
    }
    local sbody = knownBody(TWELVE_SEXED)
    cases[#cases + 1] = { "sex", { TWELVE_SEXED, replaceAt(sbody, 5, "X") }, "sex" }
    for _, case in ipairs(cases) do
      local defs, b = TWELVE, case[2]
      if type(b) == "table" then defs, b = b[1], b[2] end
      local accepted, past = forge(defs, b)
      T.eq(accepted, 0, case[1] .. ": accepted")
      T.eq(#past, 1, case[1] .. ": strings past the checksum")
      T.truthy(past[1] and past[1]:find(case[3]), case[1] .. ": reason " .. tostring(past[1]))
    end
  end)

  T.it("refuses a string written for different gene definitions", function()
    local s = G.serialize(TWELVE, sampleGenomes(TWELVE, 1, 7)[1])
    local other = copy(TWELVE)
    other.loci[5].alleles[6] = "f" -- one more allele changes the layout's fingerprint
    other.loci[5].dominance[5] = "f"
    T.eq(G.validateDefs(other), true)
    local g, reason = G.deserialize(other, s)
    T.eq(g, nil)
    T.truthy(reason:find("different gene definitions"), reason)
    T.truthy(select(2, G.deserialize(MENDEL, s)):find("different gene definitions"))
  end)

  T.it("refuses non-strings, bad lengths, foreign characters and bad defs with a reason", function()
    local s = G.serialize(TWELVE, sampleGenomes(TWELVE, 1, 8)[1])
    local bad = { 42, true, {}, "", "short", string.rep("A", 300), s .. "A", s:sub(2),
      replaceAt(s, 5, "|"), replaceAt(s, 5, " "), replaceAt(s, 5, "\0"), replaceAt(s, 5, "\233") }
    for i = 1, #bad do
      local g, reason = G.deserialize(TWELVE, bad[i])
      T.eq(g, nil, "accepted bad input " .. i)
      T.eq(type(reason), "string", "no reason for bad input " .. i)
    end
    T.truthy(select(2, G.deserialize(TWELVE, string.rep("A", 300))):find("length"), "an oversized string is refused for its length")
    T.truthy(select(2, G.deserialize(TWELVE, replaceAt(s, 5, "|"))):find("character"), "a foreign character is refused as such")
    local g, reason = G.deserialize(nil, s)
    T.eq(g, nil)
    T.truthy(reason:find("defs must be a table"), reason)
    local hostile = setmetatable({}, { __index = function() error("boom") end })
    T.eq((G.deserialize(hostile, s)), nil)
  end)

  T.it("never errors on 9,000 fuzzed strings, and accepts only strings it would write", function()
    local rng = newRng(99)
    local function check(defs, s)
      local ok, g, reason = pcall(G.deserialize, defs, s)
      T.truthy(ok, "deserialize errored: " .. tostring(g))
      if g ~= nil then
        T.eq(G.serialize(defs, g), s, "accepted a string it would not write")
      else
        T.eq(type(reason), "string", "refused without a reason")
      end
    end
    for _, defs in ipairs({ TWELVE, TWELVE_SEXED }) do
      local valid = G.serialize(defs, sampleGenomes(defs, 1, 9)[1])
      for _ = 1, 1500 do -- random bytes, random lengths
        local t = {}
        for k = 1, math.floor(rng() * 80) do t[k] = string.char(math.floor(rng() * 256)) end
        check(defs, table.concat(t))
      end
      for _ = 1, 1500 do -- the right length in the right alphabet
        local t = {}
        for k = 1, #valid do
          local x = math.floor(rng() * 64) + 1
          t[k] = B64:sub(x, x)
        end
        check(defs, table.concat(t))
      end
      for _ = 1, 1500 do -- small edits of a valid string: replace, insert or delete one byte
        local at, ch = math.floor(rng() * #valid) + 1, string.char(math.floor(rng() * 256))
        local r = rng()
        if r < 1 / 3 then check(defs, replaceAt(valid, at, ch))
        elseif r < 2 / 3 then check(defs, valid:sub(1, at - 1) .. ch .. valid:sub(at))
        else check(defs, valid:sub(1, at - 1) .. valid:sub(at + 1)) end
      end
    end
  end)
end)

T.describe("Genetics.hash", function()
  T.it("gives equal genomes equal hashes and different genomes different hashes", function()
    local byHash, byString = {}, {}
    for _, g in ipairs(sampleGenomes(TWELVE, 3000, 31)) do
      local h, s = G.hash(g), G.serialize(TWELVE, g)
      T.eq(G.hash(G.deserialize(TWELVE, s)), h, "an equal copy hashes differently")
      T.truthy(byHash[h] == nil or byHash[h] == s, "two different genomes share hash " .. h)
      T.truthy(byString[s] == nil or byString[s] == h, "one genome has two hashes")
      byHash[h], byString[s] = s, h
    end
  end)

  T.it("dedupes by genotype: Ff/RW x Ff/RW children carry exactly 3 x 3 = 9 distinct hashes", function()
    local A = { fin = { "F", "f" }, hue = { "R", "W" } }
    local B = { fin = { "f", "F" }, hue = { "W", "R" } }
    local rng, distinct, count = newRng(41), {}, 0
    for _ = 1, 2000 do
      local h = G.hash(G.cross(MENDEL, A, B, rng))
      if not distinct[h] then distinct[h], count = true, count + 1 end
    end
    T.eq(count, 9)
  end)

  T.it("keeps linkage phase: coupling AB/ab and repulsion Ab/aB hash differently", function()
    local defs = linkDefs(0.1)
    local coupling = G.deserialize(defs, G.serialize(defs, { A = { "A", "a" }, B = { "B", "b" } }))
    local repulsion = G.deserialize(defs, G.serialize(defs, { A = { "A", "a" }, B = { "b", "B" } }))
    T.truthy(G.hash(coupling) ~= G.hash(repulsion))
  end)

  T.it("is a short printable string, and refuses a non-genome loudly", function()
    local h = G.hash(sampleGenomes(TWELVE, 1, 32)[1])
    T.truthy(type(h) == "string" and #h == 8 and h:find("^[A-Za-z0-9%-_]+$"), "hash " .. tostring(h))
    T.raises(function() G.hash(nil) end, "genome", "hash of nil")
  end)
end)

T.describe("Genetics: determinism and speed", function()
  T.it("repeats every draw exactly for the same seed, and differs for another", function()
    local parents = newRng(1)
    local a0, b0 = G.newGenome(COMPLEX, parents), G.newGenome(COMPLEX, parents)
    local function run(seed)
      local rng, out, a, b = newRng(seed), {}, a0, b0
      for i = 1, 300 do
        local child = G.cross(COMPLEX, a, b, rng)
        out[i] = G.serialize(COMPLEX, child)
        a, b = b, child
      end
      return table.concat(out, ",")
    end
    T.eq(run(7), run(7))
    T.truthy(run(7) ~= run(8), "different seeds gave the same lineage")
  end)

  T.it("runs 10,000 crosses of 12-locus genomes in under a second of CPU (Lua 5.1)", function()
    local rng = newRng(5)
    local a, b = G.newGenome(TWELVE, rng), G.newGenome(TWELVE, rng)
    G.cross(TWELVE, a, b, rng) -- compile and cache the definition first
    local t0 = os.clock()
    for _ = 1, 10000 do G.cross(TWELVE, a, b, rng) end
    local dt = os.clock() - t0
    T.truthy(dt < 1, string.format("10k crosses took %.3f s", dt))
  end)
end)

-- The documented string format, re-implemented here from the documentation (not from the code), to
-- forge strings with valid checksums and reach every validation branch.
local function docChecksum(body)
  local h = 0
  for k = 1, #body do h = (h * 67 + body:byte(k)) % 4093 end
  local hi, lo = math.floor(h / 64) + 1, h % 64 + 1
  return body .. B64:sub(hi, hi) .. B64:sub(lo, lo)
end

T.describe("Genetics: the saved string format is frozen", function()
  T.it("writes the golden strings an independent implementation of the documented format writes", function()
    -- From an independent Python implementation of the documented layout (see the slice report).
    T.eq(G.serialize(MENDEL, { fin = { "f", "F" }, hue = { "W", "W" } }), "Bl7sABBBAW")
    T.eq(G.serialize(SEXED, { fin = { "F", "F" }, hue = { "R", "W" }, sex = "M" }), "BvYHMAAABPU")
    -- Linked pairs: the haplotypes are sorted together, keeping the phase (inputs deliberately unsorted).
    local link = linkDefs(0.1)
    T.eq(G.serialize(link, { A = { "a", "A" }, B = { "b", "B" } }), "B4y7ABABVD", "coupling")
    T.eq(G.serialize(link, { A = { "a", "A" }, B = { "B", "b" } }), "B4y7ABBAWF", "repulsion")
  end)

  T.it("never errors on 6,000 forged strings with valid checksums, and accepts only strings it writes", function()
    local rng, accepted = newRng(123), 0
    for _, defs in ipairs({ TWELVE, TWELVE_SEXED }) do
      local valid = G.serialize(defs, sampleGenomes(defs, 1, 10)[1])
      local head = defs.sexed and 5 or 4 -- version, fingerprint (and sex) stay intact
      for _ = 1, 3000 do
        -- Change one or two allele characters (mostly to in-range values), then fix the checksum.
        local body = valid:sub(1, -3)
        for _ = 1, rng() < 0.5 and 1 or 2 do
          local at = head + 1 + math.floor(rng() * (#body - head))
          local x = rng() < 0.7 and math.floor(rng() * 5) + 1 or math.floor(rng() * 64) + 1
          body = replaceAt(body, at, B64:sub(x, x))
        end
        local s = docChecksum(body)
        local ok, g, reason = pcall(G.deserialize, defs, s)
        T.truthy(ok, "deserialize errored: " .. tostring(g))
        if g ~= nil then
          accepted = accepted + 1
          T.eq(G.serialize(defs, g), s, "accepted a string it would not write")
        else
          T.eq(type(reason), "string", "refused without a reason")
        end
      end
    end
    T.truthy(accepted > 0, "no forged string was valid, so acceptance went untested")
  end)
end)

T.describe("Genetics: numeric edges and definition changes", function()
  T.it("refuses a string written under a different linkage", function()
    local linked = linkDefs(0.1)
    local unlinked = { loci = copy(linked.loci) }
    local s = G.serialize(unlinked, { A = { "A", "a" }, B = { "b", "B" } })
    local g, reason = G.deserialize(linked, s)
    T.eq(g, nil, "an unlinked genome was read as linked")
    T.truthy(reason and reason:find("different gene definitions"), tostring(reason))
  end)

  T.it("keeps predict and cross in step for extreme mutation weights", function()
    local function mdefs(rate, to)
      return { loci = { { name = "m", kind = "discrete", alleles = { "a", "b", "c" }, freq = { a = 1 },
        dominance = { { "a", "b", "c" } }, mutation = { rate = rate, to = to } } } }
    end
    local aa = { m = { "a", "a" } }
    local huge, tiny = mdefs(1, { b = 1e308, c = 1e308 }), mdefs(0.5, { b = 5e-324 })
    local ph, pt = G.predict(huge, aa, aa), G.predict(tiny, aa, aa)
    T.truthy(ph and pt, "predict refused a valid cross")
    distNear(ph and ph.genotypes.m, { ["b/b"] = 0.25, ["b/c"] = 0.5, ["c/c"] = 0.25 }, 1e-12, "huge weights")
    distNear(pt and pt.genotypes.m, { ["a/a"] = 0.25, ["a/b"] = 0.5, ["b/b"] = 0.25 }, 1e-12, "tiny weight")
    local rng, n, bc = newRng(6), 4000, 0
    for _ = 1, n do
      if genotypeKey(huge, "m", G.cross(huge, aa, aa, rng).m) == "b/c" then bc = bc + 1 end
    end
    proportionNear(bc, n, 0.5, "b/c from cross with huge weights")
  end)

  T.it("predicts many incommensurate additive loci without enumerating their sums", function()
    local N = 20 -- effects 3^(k-1): all 3^20 (about 3.5 billion) sums are distinct
    local defs = { loci = {}, traits = { { name = "x", loci = {}, min = 0, max = 1, env = { e = 1 } } } }
    local het = {}
    for k = 1, N do
      defs.loci[k] = { name = "q" .. k, kind = "additive", alleles = { "a", "b" }, freq = { a = 0.5, b = 0.5 },
        effects = { a = 0, b = 3 ^ (k - 1) } }
      defs.traits[1].loci[k] = "q" .. k
      het["q" .. k] = { "a", "b" }
    end
    local t0 = os.clock()
    local res = G.predict(defs, het, het)
    local dt = os.clock() - t0
    T.truthy(dt < 0.2, string.format("predict took %.3f s", dt))
    local q = res and res.quantitative.x or {}
    near(q.mean, 0.5, 1e-12, "mean")
    near(q.variance, (3 ^ N + 1) / (16 * (3 ^ N - 1)), 1e-12, "variance") -- sum of e_k^2 / 2, over (3^N - 1)^2
    -- An environment that can push it into the clamp needs the sums themselves: that trait is marked
    -- unavailable, not attempted, and the rest of the preview still comes back (verifier genetics-1).
    t0 = os.clock()
    local p, reason = G.predict(defs, het, het, { e = 0.1 })
    dt = os.clock() - t0
    T.truthy(p, "the whole preview was refused: " .. tostring(reason))
    T.eq(p and p.quantitative.x, nil, "an exact enumeration of 3^20 sums was attempted")
    T.truthy(p and p.unavailable and type(p.unavailable.x) == "string", "trait x is not marked unavailable")
    T.truthy(dt < 0.5, string.format("refusing took %.3f s", dt))
    -- A narrow decimal range gets the same exact moments, scaled to its span (0.2 of [0, 1]).
    local narrow = copy(defs) -- a fresh table: a definition is immutable once used
    narrow.traits[1].min, narrow.traits[1].max = 0.1, 0.3
    local r = G.predict(narrow, het, het)
    T.truthy(r, "refused although no environment term can clamp it")
    near(r and r.quantitative.x.mean, 0.2, 1e-12, "mean on [0.1, 0.3]")
    near(r and r.quantitative.x.variance, 0.04 * (3 ^ N + 1) / (16 * (3 ^ N - 1)), 1e-12, "variance on [0.1, 0.3]")
  end)

  T.it("treats rounding noise as no clamp: a shuffled trait of 14 loci is still predicted without env", function()
    -- Found by a scratch search: summing in trait order vs unit order rounds differently, which once
    -- made 35 of 400 such traits look clamped and get refused. Effects e_k = 3^(k-1) * (0.1 + 0.01 * (k % 13)).
    local N, defs, het, sumE, sumE2 = 14, { loci = {}, traits = { { name = "x", loci = {}, min = 0.1, max = 0.4 } } }, {}, 0, 0
    for k = 1, N do
      local e = (3 ^ (k - 1)) * (0.1 + 0.01 * (k % 13))
      defs.loci[k] = { name = "q" .. k, kind = "additive", alleles = { "a", "b" }, freq = { a = 0.5, b = 0.5 }, effects = { a = 0, b = e } }
      defs.traits[1].loci[k] = "q" .. ((k * 5 + 1) % N + 1) -- a shuffled order
      het["q" .. k] = { "a", "b" }
      sumE, sumE2 = sumE + e, sumE2 + e * e
    end
    local p, reason = G.predict(defs, het, het)
    T.truthy(p, "refused without an environment term: " .. tostring(reason))
    -- Each heterozygous locus adds e (mean) and e^2 / 2 (variance) to G, which spans [0, 2 * sum(e)].
    near(p and p.quantitative.x.mean, 0.25, 1e-12, "mean")
    near(p and p.quantitative.x.variance, 0.09 * (sumE2 / 2) / (4 * sumE * sumE), 1e-12, "variance")
  end)

  T.it("keeps trait arithmetic finite at the edges of the number range", function()
    local defs = { loci = { { name = "e1", kind = "additive", alleles = { "a", "b" }, freq = { a = 0.5, b = 0.5 }, effects = { a = 0, b = 2 } } },
      traits = { { name = "t", loci = { "e1" }, min = 0, max = 1e100, env = { x = 1e100 } } } }
    near(G.express(defs, { e1 = { "a", "b" } }).t, 5e99, 1e86, "the middle of [0, 1e100]")
    T.raises(function() G.express(defs, { e1 = { "a", "b" } }, { x = 1e300 }) end, "env", "an overflowing environment term")
    for _, bad in ipairs({ { min = 0, max = 1e308 }, { min = -1e308, max = 1e308 } }) do
      local wide = copy(defs)
      wide.traits[1].min, wide.traits[1].max = bad.min, bad.max
      local ok, reason = G.validateDefs(wide)
      T.eq(ok, nil, "range [" .. bad.min .. ", " .. bad.max .. "] was accepted")
      T.truthy(reason and reason:find("1e%+?100"), tostring(reason))
    end
    local big = copy(defs)
    big.loci[1].effects.b = 1e300
    T.eq((G.validateDefs(big)), nil, "an effect of 1e300 was accepted")
  end)

  T.it("refuses probabilities too small to sample or predict exactly", function()
    local d = { loci = { { name = "w", kind = "discrete", alleles = { "a", "b" }, freq = { a = 1, b = 1e-300 },
      dominance = { "a", "b" }, impossible = { { "a", "a" }, { "a", "b" } } } } }
    local ok, reason = G.validateDefs(d)
    T.eq(ok, nil, "a 1e-300 frequency was accepted")
    T.truthy(reason and reason:find("too small"), tostring(reason))
    -- Only C/C is viable, through two mutations at rate 1e-200: its probability underflows to 0.
    local tinyRate = { loci = { { name = "x", kind = "discrete", alleles = { "A", "B", "C" }, freq = { A = 0.5, B = 0.5 },
      dominance = { { "A", "B", "C" } }, mutation = { rate = 1e-200, to = { C = 1 } },
      impossible = { { "A", "B" }, { "A", "C" }, { "B", "C" } } } } }
    local tinyWeight = copy(tinyRate)
    tinyWeight.loci[1].mutation = { rate = 0.1, to = { B = 1, C = 1e-300 } }
    local tinyLink = linkDefs(1e-300)
    for what, defs in pairs({ ["mutation rate"] = tinyRate, ["mutation weight"] = tinyWeight, recombination = tinyLink }) do
      local ok2, why = G.validateDefs(defs)
      T.eq(ok2, nil, "a tiny " .. what .. " was accepted")
      T.truthy(why and why:find("too small"), what .. ": " .. tostring(why))
    end
  end)

  T.it("keeps huge constant effects from swamping small ones, in any summing order", function()
    -- pos and neg add +2e16 and -2e16 whatever their alleles; only var (effects 0 and 1) varies.
    local function defs(order)
      return { loci = {
        { name = "pos", kind = "additive", alleles = { "a", "b" }, freq = { a = 0.5, b = 0.5 }, effects = { a = 1e16, b = 1e16 } },
        { name = "var", kind = "additive", alleles = { "a", "b" }, freq = { a = 0.5, b = 0.5 }, effects = { a = 0, b = 1 } },
        { name = "neg", kind = "additive", alleles = { "a", "b" }, freq = { a = 0.5, b = 0.5 }, effects = { a = -1e16, b = -1e16 } },
      }, traits = { { name = "t", loci = order, min = 0, max = 1 } } }
    end
    local het = { pos = { "a", "b" }, var = { "a", "b" }, neg = { "a", "b" } }
    for _, order in ipairs({ { "pos", "neg", "var" }, { "pos", "var", "neg" } }) do
      local d, tag = defs(order), table.concat(order, ",")
      near(G.express(d, het).t, 0.5, 1e-12, "express, order " .. tag)
      local q = G.predict(d, het, het).quantitative.t -- var's values 0, 0.5, 1 with weights 1:2:1
      near(q.mean, 0.5, 1e-12, "predicted mean, order " .. tag)
      near(q.variance, 0.125, 1e-12, "predicted variance, order " .. tag)
    end
  end)

  T.it("keeps a tiny value from underflowing on its way into a huge range", function()
    local d = { loci = { { name = "x", kind = "additive", alleles = { "a", "b", "c" }, freq = { a = 0.5, b = 0.5 },
      effects = { a = 0, b = 1e-250, c = 1e100 } } }, traits = { { name = "t", loci = { "x" }, min = 0, max = 1e100 } } }
    near(G.express(d, { x = { "a", "b" } }).t, 5e-251, 1e-262, "express a/b") -- 1e100 * 1e-250 / 2e100
    near(G.predict(d, { x = { "a", "a" } }, { x = { "a", "b" } }).quantitative.t.mean, 2.5e-251, 1e-262, "predicted mean")
  end)

  T.it("keeps the moments of a vanishingly rare tail that is all the clamp lets through", function()
    -- 20 loci (effects 0 and 1), a/a x a/a, each copy mutating to b at 1e-9. A shift of -39.5/40 of the
    -- range pins every child at min (0) except G = 40, probability (1e-18)^20 = 1e-360, which sits at 1.25e98.
    local d = { loci = {}, traits = { { name = "t", loci = {}, min = 0, max = 1e100, env = { e = 1 } } } }
    local aa = {}
    for k = 1, 20 do
      d.loci[k] = { name = "q" .. k, kind = "additive", alleles = { "a", "b" }, freq = { a = 1 }, effects = { a = 0, b = 1 },
        mutation = { rate = 1e-9, to = { b = 1 } } }
      d.traits[1].loci[k] = "q" .. k
      aa["q" .. k] = { "a", "a" }
    end
    local q = G.predict(d, aa, aa, { e = -39.5 / 40 * 1e100 }).quantitative.t
    near(q.mean, 1.25e-262, 1e-271, "mean") -- 1e-360 * 1.25e98
    near(q.variance, 1.5625e-164, 1e-173, "variance") -- 1e-360 * (1.25e98)^2; the mean's square is negligible
  end)

  T.it("enumerates up to MAX_SUPPORT distinct sums under a clamping environment, and no further", function()
    T.eq(G.MAX_SUPPORT, 65536)
    local function defs(N)
      local d, het = { loci = {}, traits = { { name = "x", loci = {}, min = 0, max = 1, env = { e = 1 } } } }, {}
      for k = 1, N do
        d.loci[k] = { name = "q" .. k, kind = "additive", alleles = { "a", "b" }, freq = { a = 0.5, b = 0.5 },
          effects = { a = 0, b = 3 ^ (k - 1) } }
        d.traits[1].loci[k] = "q" .. k
        het["q" .. k] = { "a", "b" }
      end
      return d, het
    end
    local d10, h10 = defs(10) -- 3^10 = 59049 distinct sums: within the limit
    local p10 = G.predict(d10, h10, h10, { e = 0.1 })
    T.truthy(p10 and p10.quantitative.x, "59049 sums were refused")
    T.eq(p10 and p10.unavailable, nil, "nothing is unavailable within the limit")
    local d11, h11 = defs(11) -- 3^11 = 177147: past it, so only that trait is unavailable
    local p11 = G.predict(d11, h11, h11, { e = 0.1 })
    T.eq(p11 and p11.quantitative.x, nil, "177147 sums were enumerated")
    T.truthy(p11 and p11.unavailable and p11.unavailable.x, "trait x is not marked unavailable")
  end)

  T.it("keeps a tiny variance from underflowing", function()
    local d = { loci = { { name = "x", kind = "additive", alleles = { "a", "b", "c" }, freq = { a = 0.5, b = 0.5 },
      effects = { a = 0, b = 1e-100, c = 1e100 } } }, traits = { { name = "t", loci = { "x" }, min = 0, max = 1e100 } } }
    -- a/a x a/b: half the children a/a (value 0), half a/b (value 5e-101).
    local q = G.predict(d, { x = { "a", "a" } }, { x = { "a", "b" } }).quantitative.t
    near(q.mean, 2.5e-101, 1e-112, "mean")
    near(q.variance, 6.25e-202, 1e-213, "variance")
  end)
end)

-- Verifier genetics-1: past MAX_SUPPORT, predict returned nil for the whole preview, discrete odds
-- included, on a valid cross that cross breeds normally. Only the trait it cannot predict exactly is
-- marked unavailable; everything else still comes back.
T.describe("Genetics.predict: one trait past MAX_SUPPORT (verifier genetics-1)", function()
  T.it("marks only that trait unavailable and still predicts the discrete odds and the other traits", function()
    local d = { loci = {
      { name = "fin", kind = "discrete", alleles = { "F", "f" }, freq = { F = 0.5, f = 0.5 }, dominance = { "F", "f" } },
      { name = "t1", kind = "additive", alleles = { "a", "b" }, freq = { a = 0.5, b = 0.5 }, effects = { a = 0, b = 1 } },
    }, traits = {
      { name = "growth", loci = {}, min = 0, max = 1, env = { e = 1 } },
      { name = "tail", loci = { "t1" }, min = 0, max = 2 },
    } }
    local parent = { fin = { "F", "f" }, t1 = { "a", "b" } }
    for k = 1, 11 do -- effects 3^(k-1): 3^11 = 177147 distinct sums, past MAX_SUPPORT
      d.loci[#d.loci + 1] = { name = "g" .. k, kind = "additive", alleles = { "a", "b" }, freq = { a = 0.5, b = 0.5 },
        effects = { a = 0, b = 3 ^ (k - 1) } }
      d.traits[1].loci[k] = "g" .. k
      parent["g" .. k] = { "a", "b" }
    end
    T.truthy(G.cross(d, parent, parent, newRng(7)), "cross breeds these parents")
    local p, reason = G.predict(d, parent, parent, { e = 0.1 })
    T.truthy(p, "the whole preview was refused: " .. tostring(reason))
    if not p then return end
    distNear(p.discrete.fin, { F = 0.75, f = 0.25 }, 1e-12, "fin")
    distNear(p.genotypes.fin, { ["F/F"] = 0.25, ["F/f"] = 0.5, ["f/f"] = 0.25 }, 1e-12, "fin genotypes")
    near(p.quantitative.tail and p.quantitative.tail.mean, 1, 1e-12, "tail mean") -- G 0, 1, 2 with 1:2:1
    near(p.quantitative.tail and p.quantitative.tail.variance, 0.5, 1e-12, "tail variance")
    T.eq(p.quantitative.growth, nil, "growth predicted")
    T.truthy(p.unavailable and type(p.unavailable.growth) == "string" and p.unavailable.growth:find("distinct allele sums"),
      "growth is not marked unavailable with a reason")
    T.eq(p.unavailable and p.unavailable.tail, nil, "tail marked unavailable")
  end)
end)
