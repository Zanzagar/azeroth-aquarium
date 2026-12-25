-- The 12 inherited traits as a definition table for Sim/Genetics.lua (its header gives the format), and the wild
-- frequencies by water. Implements docs/design/owner-forks.md#decided-breeding-2026-12-01; the traits are
-- docs/design/gdd.md:413-421. Pure data, no WoW API.
--
-- FINAL FROM THE FIRST SAVED FISH: the loci's order and names, each `alleles` list, and that there is no `sexed`, no
-- `linkage` and no `impossible` pair. Every saved traits string carries a fingerprint of all but the last, and
-- Genetics.deserialize refuses a string with another one, and each string with an `impossible` pair. So a change there needs a
-- SavedVariables migration that rewrites every fish; tests/test_genes.lua pins the string of every pair. Frequencies, labels,
-- dominance, blends, effects, mutation and the measured traits do not touch the strings and may change.
--
-- RESERVED, so that later rungs need no such migration: the marks m2 to m15 (docs/design/depths-and-shores.md:242-259
-- names six of them) and the water w4 (Tidal, :353). They have frequency 0 and no mutation leads to them. A later rung
-- gives one a `labels` entry and a frequency; its name in the list stays.
-- At most 16 alleles a locus, so that a copy still fits K16's 4 bits (docs/design/gdd.md:195).
local _, ns = ...

local Genes = {}
ns.Genes = Genes

local K = ns.K -- Data/Constants.lua, which the TOC loads before this file

-- TUNABLE: wild copy frequencies that no document gives. Provisional defaults; each row sums to 1.
Genes.TUNABLE = {
  provisional = true,
  growth = { ["0"] = 0.4, ["1"] = 0.3, ["2"] = 0.2, ["3"] = 0.1 }, -- low values common: breeding has room to climb
  bounty = { ["0"] = 0.6, ["1"] = 0.3, ["2"] = 0.1 }, -- a mean yield of 1.0, K35's early figure (docs/design/gdd.md:214)
  temperament = { Placid = 0.106, Shoaling = 0.120, Curious = 0.142, Flighty = 0.185, Ornery = 0.447 }, -- each shows on about a fifth
  fertility = { ["0"] = 0.4, ["1"] = 0.4, ["2"] = 0.2 }, -- a mean clutch of 3.6: the large ones are bred
  tempo = { ["0"] = 0.25, ["1"] = 0.5, ["2"] = 0.25 }, -- even: wild fish grow at K19's own pace on average
  water = { own = 0.96, other = 0.03, twilight = 0.01 }, -- most fish are of their own water; a second one is a find
}
local WILD = Genes.TUNABLE

local function mutation(to) return { rate = K.K17.perCopy, to = to } end -- without `to`, any other allele alike

local function additive(name, alleles, freq)
  local effects = {}
  for _, a in ipairs(alleles) do effects[a] = tonumber(a) end
  return { name = name, kind = "additive", alleles = alleles, effects = effects, freq = freq, mutation = mutation() }
end

local function waterFreq(own, other)
  return { [own] = WILD.water.own, [other] = WILD.water.other, twilight = WILD.water.twilight }
end

local MARKS = { "Starlit", "m2", "m3", "m4", "m5", "m6", "m7", "m8", "m9", "m10", "m11", "m12", "m13", "m14", "m15" }

Genes.defs = {
  loci = {
    additive("growth1", { "0", "1", "2", "3" }, WILD.growth),
    additive("growth2", { "0", "1", "2", "3" }, WILD.growth),
    additive("growth3", { "0", "1", "2", "3" }, WILD.growth),
    additive("bounty1", { "0", "1", "2" }, WILD.bounty),
    additive("bounty2", { "0", "1", "2" }, WILD.bounty),
    { name = "hardiness", kind = "discrete", alleles = { "Hardy", "Delicate" },
      freq = { Hardy = K.K49.hardyCopy, Delicate = 1 - K.K49.hardyCopy },
      dominance = { "Hardy", "Delicate" }, mutation = mutation() },
    { name = "temperament", kind = "discrete", alleles = { "Placid", "Shoaling", "Curious", "Flighty", "Ornery" },
      freq = WILD.temperament,
      dominance = { "Placid", "Shoaling", "Curious", "Flighty", "Ornery" }, mutation = mutation() },
    { name = "sheen", kind = "discrete", alleles = { "Plain", "Gleam", "Ghost" },
      freq = { Plain = 1 - K.K49.gleamCopy - K.K49.ghostCopy, Gleam = K.K49.gleamCopy, Ghost = K.K49.ghostCopy },
      dominance = { "Plain", { "Gleam", "Ghost" } }, blends = { { "Gleam", "Ghost", "Opaline" } }, mutation = mutation() },
    -- Two different marks show as "a+b", which is no matched pair (K14). No mutation: K17's mythic mark is a rule about
    -- roe in a matching chamber, not about copies.
    { name = "mark", kind = "discrete", alleles = { "none", unpack(MARKS) },
      freq = { none = 1 - K.K49.starlitCopy, Starlit = K.K49.starlitCopy },
      dominance = { "none", MARKS } },
    additive("fertility", { "0", "1", "2" }, WILD.fertility),
    additive("tempo", { "0", "1", "2" }, WILD.tempo),
    { name = "water", kind = "discrete", alleles = { "fresh", "salt", "twilight", "w4" },
      freq = waterFreq("fresh", "salt"),
      dominance = { { "fresh", "salt", "twilight", "w4" } }, mutation = mutation({ fresh = 1, salt = 1, twilight = 1 }) },
  },
  traits = {
    { name = "percentile", loci = { "growth1", "growth2", "growth3" }, min = 0, max = 1 }, -- of adult weight
    { name = "yield", loci = { "bounty1", "bounty2" }, min = K.K8.yieldMin, max = K.K8.yieldMax }, -- times production
    { name = "clutch", loci = { "fertility" }, min = K.K18.clutchMin, max = K.K18.clutchMax }, -- roe, not yet a whole number
    { name = "tempoHours", loci = { "tempo" }, min = -K.K19.tempoHours, max = K.K19.tempoHours }, -- hours of care added until adult
  },
}

-- frequencies(water) -> what Genetics.newGenome takes as opts.freq for a wild fish of a species of that water, or nil
-- for the defaults of Genes.defs, which are fresh water's. water: "fresh", "salt" or nil.
function Genes.frequencies(water)
  if water == "salt" then return { water = waterFreq("salt", "fresh") } end
  return nil
end
