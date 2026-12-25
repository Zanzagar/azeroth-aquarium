-- Data/Genes.lua: the 12 wild traits as a definition table for Sim/Genetics.lua.
-- Implements docs/design/owner-forks.md#decided-breeding-2026-12-01 (stub-verified: pure Lua, no WoW API).
-- Expected values are written out from docs/design/gdd.md section 6.5 and rows K8, K17-K19 and K49, never read
-- back from the table under test.
local T = ...
local W = dofile("tests/stubs/wow_env.lua")
local ns = W.loadAddon((W.new()))
local G, Genes = ns.Genetics, ns.Genes

-- The lists every saved fish is written with, in order (gdd.md:413-421). m2 to m15 and w4 are reserved.
local ALLELES = {
  { "growth1", "0 1 2 3" }, { "growth2", "0 1 2 3" }, { "growth3", "0 1 2 3" },
  { "bounty1", "0 1 2" }, { "bounty2", "0 1 2" },
  { "hardiness", "Hardy Delicate" },
  { "temperament", "Placid Shoaling Curious Flighty Ornery" },
  { "sheen", "Plain Gleam Ghost" },
  { "mark", "none Starlit m2 m3 m4 m5 m6 m7 m8 m9 m10 m11 m12 m13 m14 m15" },
  { "fertility", "0 1 2" },
  { "tempo", "0 1 2" },
  { "water", "fresh salt twilight w4" },
}

T.describe("Genes.defs", function()
  T.it("is a definition the engine accepts, without sexes", function()
    local ok, why = G.validateDefs(Genes.defs)
    T.eq(ok, true, tostring(why))
    T.falsy(Genes.defs.sexed, "sexed")
  end)

  T.it("holds the 12 traits and their final allele lists, at most 16 to a trait", function()
    local loci = Genes.defs.loci
    T.eq(#loci, 12, "traits")
    for i, want in ipairs(ALLELES) do
      T.eq(loci[i].name, want[1], "trait " .. i)
      T.eq(table.concat(loci[i].alleles, " "), want[2], want[1])
      T.truthy(#loci[i].alleles <= 16, want[1] .. ": more than 4 bits a copy (K16)")
    end
  end)
end)

-- One fixed fish, with the first or the last value of every list in it.
local function goldenFish()
  return { growth1 = { "0", "3" }, growth2 = { "1", "2" }, growth3 = { "3", "3" }, bounty1 = { "0", "2" }, bounty2 = { "1", "1" },
    hardiness = { "Hardy", "Delicate" }, temperament = { "Placid", "Ornery" }, sheen = { "Gleam", "Ghost" },
    mark = { "Starlit", "m15" }, fertility = { "0", "2" }, tempo = { "1", "2" }, water = { "salt", "w4" } }
end

-- Every fish in every save carries this string's first four characters. If this test fails, no saved fish can be read
-- any more: put the names and lists back, or ship a SavedVariables migration that rewrites every `traits` string,
-- with its own test. The literal was worked out apart from the addon, from the lists above and the codec's description.
local GOLDEN = "Bn9GADBCDDACBBABAEBCBPACBCBDtW"

-- The same fish with every pair of copies it can have at each trait, the values kept for later rungs included: 224 strings, in
-- which each of the codec's 64 characters occurs. Four characters stand for each: the pair's own two, and the string's last two.
-- They were worked out apart from the addon as well. One that fails alone, after an `impossible` pair for example, is a
-- bloodline that no save can bring back.
local PAIRS = {
  growth1 = "AAse ABCI ACXv ADtW BBq_ BCAp BDWQ CCpg CD_H DDoB",
  growth2 = "AAoI ABIs ACpN ADJx BBM1 BCtW BDN6 CCxf CDSD DDWM",
  growth3 = "AAei AB48 ACTZ ADtz BBje BC94 BDYV CCoa CDC3 DDtW",
  bounty1 = "AAk0 ABpF ACtW BBHH BCLY CCpX",
  bounty2 = "AAk3 AB4v ACMq BBtW BCBR CC11",
  hardiness = "AA63 ABtW BBjJ",
  temperament = "AATp ABKF ACAh AD26 AEtW BBI7 BC_U BD1w BEsM CC-K CD0m CErC DDzc DEp4 EEou",
  sheen = "AAGU ABpL ACMF BBKf BCtW CCOq",
  mark = "AA51 AB8B AC-N ADAc AECo AFE0 AGHA AHJM AILY AJNk AKPw ALR8 AMUI ANWU AOYg APas BBOu BCQ6 BDTG BEVS BFXe BGZq " ..
    "BHb2 BIeC BJgO BKia BLkm BMmy BNo- BOrK BPtW CCjk CDlw CEn8 CFqI CGsU CHug CIws CJy4 CK1E CL3Q CM5c CN7o CO90 CPAD " ..
    "DD4a DE6m DF8y DG-- DHBN DIDZ DJFl DKHx DLJ9 DMMJ DNOV DOQh DPSt EENT EFPf EGRr EHT3 EIWD EJYP EKab ELcn EMez ENg_ " ..
    "EOjL EPlX FFiJ FGkV FHmh FIot FJq5 FKtF FLvR FMxd FNzp FO11 FP4B GG2_ GH5L GI7X GJ9j GK_v GLB- GMEK GNGW GOIi GPKu " ..
    "HHL4 HIOE HJQQ HKSc HLUo HMW0 HNZA HObM HPdY IIgu IJi6 IKlG ILnS IMpe INrq IOt2 IPwC JJ1k JK3w JL58 JM8I JN-U JOAj " ..
    "JPCv KKKd KLMp KMO1 KNRB KOTN KPVZ LLfT LMhf LNjr LOl3 LPoD MM0J MN2V MO4h MP6t NNJC NOLO NPNa OOd4 OPgE PPyu",
  fertility = "AAFS ABZU ACtW BBYZ BCsb CCrg",
  tempo = "AACI ABIU ACOg BBnK BCtW CCMP",
  water = "AAsQ ABsR ACsS ADsT BBtU BCtV BDtW CCuY CDuZ DDvc",
}

T.describe("Genes.defs in a save", function()
  T.it("writes and reads one fixed fish as a fixed string of 30 characters", function()
    T.eq(G.serialize(Genes.defs, goldenFish()), GOLDEN)
    T.eq(#GOLDEN, 30)
    local fish, why = G.deserialize(Genes.defs, GOLDEN)
    T.deepEq(fish, goldenFish(), tostring(why))
  end)

  T.it("writes and reads every pair of every trait as its own fixed string", function()
    for t, want in ipairs(ALLELES) do
      local name, copies, at, nextPin = want[1], {}, 4 + 2 * t, PAIRS[want[1]]:gmatch("(%S%S)(%S%S)")
      for a in want[2]:gmatch("%S+") do copies[#copies + 1] = a end
      for i, a in ipairs(copies) do
        for j = i, #copies do
          local own, last = nextPin()
          local fish, what = goldenFish(), name .. " " .. a .. "/" .. copies[j]
          fish[name] = { a, copies[j] }
          local pin = GOLDEN:sub(1, at - 2) .. own .. GOLDEN:sub(at + 1, 28) .. last
          T.eq(G.serialize(Genes.defs, fish), pin, what)
          local read, why = G.deserialize(Genes.defs, pin)
          T.deepEq(read, fish, what .. ", " .. tostring(why))
        end
      end
      T.eq(nextPin(), nil, name .. ": pairs without a fish")
    end
  end)
end)

-- A fish with the lowest or plainest pair everywhere, except for the pairs given.
local function fishWith(pairsOf)
  local fish = { growth1 = { "0", "0" }, growth2 = { "0", "0" }, growth3 = { "0", "0" }, bounty1 = { "0", "0" }, bounty2 = { "0", "0" },
    hardiness = { "Delicate", "Delicate" }, temperament = { "Ornery", "Ornery" }, sheen = { "Plain", "Plain" },
    mark = { "none", "none" }, fertility = { "0", "0" }, tempo = { "0", "0" }, water = { "fresh", "fresh" } }
  for name, pair in pairs(pairsOf) do fish[name] = pair end
  return fish
end

local function locus(name)
  for _, d in ipairs(Genes.defs.loci) do
    if d.name == name then return d end
  end
  error("no trait " .. name)
end

-- What share of wild fish shows each look of a trait: the exact sum over every pair of copies a wild fish can draw.
local function wildShares(name)
  local d, out = locus(name), {}
  for _, a in ipairs(d.alleles) do
    for _, b in ipairs(d.alleles) do
      local p = (d.freq[a] or 0) * (d.freq[b] or 0)
      if p > 0 then
        local look = G.express(Genes.defs, fishWith({ [name] = { a, b } }))[name]
        out[look] = (out[look] or 0) + p
      end
    end
  end
  return out
end

local function sharesAre(name, want)
  local got = wildShares(name)
  for look, w in pairs(want) do T.near(got[look], w[1], w[2], name .. " " .. look) end
  for look in pairs(got) do T.truthy(want[look], name .. ": unexpected look " .. look) end
end

T.describe("a wild fish", function()
  T.it("is Hardy in 51 % of cases (K49)", function()
    sharesAre("hardiness", { Hardy = { 0.51, 1e-9 }, Delicate = { 0.49, 1e-9 } })
  end)

  T.it("shows Opaline 1.25 %, Gleam and Ghost 0.625 % each, within K49's rounding", function()
    sharesAre("sheen", { Opaline = { 0.0125, 0.00005 }, Gleam = { 0.00625, 0.00005 }, Ghost = { 0.00625, 0.00005 },
      Plain = { 0.975, 0.0001 } })
  end)

  T.it("shows the Starlit mark only as a matched pair, 0.0036 % (K49)", function()
    sharesAre("mark", { Starlit = { 0.000036, 1e-9 }, none = { 0.999964, 1e-9 } })
  end)

  T.it("shows each of the five temperaments in about a fifth of cases", function()
    sharesAre("temperament", { Placid = { 0.2, 0.001 }, Shoaling = { 0.2, 0.001 }, Curious = { 0.2, 0.001 },
      Flighty = { 0.2, 0.001 }, Ornery = { 0.2, 0.001 } })
  end)
end)

T.describe("the looks of a pair", function()
  local function look(name, a, b) return G.express(Genes.defs, fishWith({ [name] = { a, b } }))[name] end

  T.it("blends one Gleam and one Ghost copy to Opaline, and hides either behind Plain", function()
    T.eq(look("sheen", "Gleam", "Ghost"), "Opaline")
    T.eq(look("sheen", "Plain", "Gleam"), "Plain")
    T.eq(look("sheen", "Plain", "Ghost"), "Plain")
  end)

  T.it("shows no mark on a carrier, and no matched mark on two different ones", function()
    T.eq(look("mark", "none", "Starlit"), "none", "a Starlit carrier")
    T.eq(look("mark", "none", "m15"), "none", "a carrier of a later mark")
    T.eq(look("mark", "Starlit", "Starlit"), "Starlit")
    T.eq(look("mark", "Starlit", "m2"), "Starlit+m2")
  end)

  T.it("shows both waters of a mixed pair", function()
    T.eq(look("water", "fresh", "salt"), "fresh+salt")
    T.eq(look("water", "salt", "twilight"), "salt+twilight")
    T.eq(look("water", "fresh", "w4"), "fresh+w4")
  end)
end)

T.describe("the measured traits", function()
  -- gdd.md: percentile (trait 1-3), K8's yield, K18's clutch, K19's hours of care more or less until adult.
  local TRAITS = {
    { name = "percentile", loci = { "growth1", "growth2", "growth3" }, top = 3, min = 0, max = 1 },
    { name = "yield", loci = { "bounty1", "bounty2" }, top = 2, min = 0.9, max = 1.3 },
    { name = "clutch", loci = { "fertility" }, top = 2, min = 2, max = 6 },
    { name = "tempoHours", loci = { "tempo" }, top = 2, min = -2, max = 2 },
  }

  T.it("run from their lowest to their highest value, in equal steps for every copy", function()
    for _, t in ipairs(TRAITS) do
      local all = {}
      for _, name in ipairs(t.loci) do all[name] = { tostring(t.top), tostring(t.top) } end
      T.near(G.express(Genes.defs, fishWith({}))[t.name], t.min, 1e-9, t.name .. " lowest")
      T.near(G.express(Genes.defs, fishWith(all))[t.name], t.max, 1e-9, t.name .. " highest")
      local step = (t.max - t.min) / (2 * t.top * #t.loci)
      for _, name in ipairs(t.loci) do
        for n = 1, t.top do
          local one = G.express(Genes.defs, fishWith({ [name] = { "0", tostring(n) } }))[t.name]
          T.near(one, t.min + n * step, 1e-9, t.name .. " with one copy of " .. n .. " at " .. name)
        end
      end
    end
  end)

  -- The exact mean over wild fish: the traits are linear, so each trait's own mean adds up.
  local function wildMean(t)
    local base, mean = G.express(Genes.defs, fishWith({}))[t.name], 0
    for _, name in ipairs(t.loci) do
      local freq = locus(name).freq
      for n = 0, t.top do
        local one = G.express(Genes.defs, fishWith({ [name] = { "0", tostring(n) } }))[t.name]
        mean = mean + 2 * freq[tostring(n)] * (one - base)
      end
    end
    return base + mean
  end

  T.it("average a yield of 1.0 (K35's early figure) and no change of growing time in wild fish", function()
    T.near(wildMean(TRAITS[2]), 1.0, 1e-9, "yield")
    T.near(wildMean(TRAITS[4]), 0, 1e-9, "tempoHours")
  end)

  T.it("average the provisional percentile 1/3 and clutch 3.6 in wild fish", function()
    T.near(wildMean(TRAITS[1]), 1 / 3, 1e-9, "percentile")
    T.near(wildMean(TRAITS[3]), 3.6, 1e-9, "clutch")
  end)
end)

-- The values kept for later rungs: they have a place in the list, and nothing may produce them yet.
local RESERVED = { w4 = true }
for n = 2, 15 do RESERVED["m" .. n] = true end

local function assertNoneReserved(fish, what)
  for name, pair in pairs(fish) do
    for i = 1, 2 do T.falsy(RESERVED[pair[i]], what .. ", " .. name) end
  end
end

T.describe("inheritance", function()
  -- Two parents alike, with two copies of one value each: a child keeps the pair unless one of its two copies mutates.
  local function childrenOf(name, a)
    local parent = fishWith({ [name] = { a, a } })
    return G.predict(Genes.defs, parent, parent).genotypes[name]
  end

  T.it("mutates one copy in a hundred (K17) of every trait but the mark, to any other value in use alike", function()
    for _, want in ipairs(ALLELES) do
      local name, used = want[1], {}
      for a in want[2]:gmatch("%S+") do
        if not RESERVED[a] then used[#used + 1] = a end
      end
      if name ~= "mark" then
        for i, a in ipairs(used) do
          local children, pairsSeen = childrenOf(name, a), 0
          T.near(children[a .. "/" .. a], 0.99 * 0.99, 1e-9, name .. " " .. a .. " unchanged")
          for j, b in ipairs(used) do
            if i ~= j then
              local key = i < j and a .. "/" .. b or b .. "/" .. a
              T.near(children[key], 2 * 0.99 * 0.01 / (#used - 1), 1e-9, name .. " " .. a .. " to " .. b)
            end
          end
          for key in pairs(children) do
            pairsSeen = pairsSeen + 1
            for b in key:gmatch("[^/]+") do T.falsy(RESERVED[b], name .. " " .. a .. " gives " .. key) end
          end
          T.eq(pairsSeen, #used * (#used + 1) / 2, name .. " " .. a .. ": pairs a child can have")
        end
      end
    end
  end)

  T.it("never makes or loses a mark by mutation (K17's mythic mark is a rule about roe)", function()
    for _, a in ipairs({ "none", "Starlit" }) do T.deepEq(childrenOf("mark", a), { [a .. "/" .. a] = 1 }) end
  end)

  T.it("draws no reserved value in the wild or in 2,000 crosses", function()
    local rng = ns.Motion.newRng(20261225)
    local a, b = G.newGenome(Genes.defs, rng), G.newGenome(Genes.defs, rng, { freq = Genes.frequencies("salt") })
    for i = 1, 2000 do
      local child = G.cross(Genes.defs, a, b, rng)
      assertNoneReserved(child, "cross " .. i)
      a, b = child, G.newGenome(Genes.defs, rng, { freq = Genes.frequencies(i % 2 == 0 and "salt" or "fresh") })
      assertNoneReserved(b, "wild fish " .. i)
    end
  end)
end)

T.describe("Genes.frequencies", function()
  T.it("leaves the defaults, which are fresh water's, for fresh or unnamed water", function()
    T.eq(Genes.frequencies("fresh"), nil)
    T.eq(Genes.frequencies(nil), nil)
    T.deepEq(locus("water").freq, { fresh = 0.96, salt = 0.03, twilight = 0.01 })
  end)

  T.it("changes only the water of a fish from salt water", function()
    T.deepEq(Genes.frequencies("salt"), { water = { salt = 0.96, fresh = 0.03, twilight = 0.01 } })
    local moved = 0
    for seed = 1, 100 do
      local fresh = G.newGenome(Genes.defs, ns.Motion.newRng(seed))
      local salt = G.newGenome(Genes.defs, ns.Motion.newRng(seed), { freq = Genes.frequencies("salt") })
      if fresh.water[1] ~= salt.water[1] then moved = moved + 1 end
      fresh.water, salt.water = nil, nil
      T.deepEq(salt, fresh, "seed " .. seed)
    end
    T.truthy(moved > 80, "fish whose water moved: " .. moved)
  end)

  T.it("gives a table of the caller's own", function()
    Genes.frequencies("salt").water.salt = 0
    T.eq(Genes.frequencies("salt").water.salt, 0.96)
  end)
end)

T.describe("Genes.TUNABLE", function()
  T.it("marks the numbers no document gives as provisional", function()
    T.eq(Genes.TUNABLE.provisional, true)
  end)
end)
