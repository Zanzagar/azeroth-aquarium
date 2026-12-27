-- Reveal: what the player knows about a fish: which of its twelve traits are open, Study, the order in which helpers open the
-- hidden ones, and odds for roe that give no hidden trait away.
-- Implements docs/design/owner-forks.md#decided-breeding-2026-12-01 (two parents, inherited traits). The rules are
-- docs/design/gdd.md:411-424 and row K21, the order docs/design/idle-progression.md:191, the talents
-- docs/design/keepers-path.md:206-207. The odds are those with which Sim/Breeding.lua makes a clutch.
-- Pure: no WoW API, no clock, no rolls. Reveal.study alone writes, into the record it is given; the caller answers for ns.readOnly.
--
-- mask = the traits that are known, a whole number from 0 to 4095 that a resident's `rev` holds: 2^(n-1) for the trait n of
-- Reveal.TRAITS. A known trait is known with both its copies.
--   Reveal.TRAITS             the names in ns.Genes.defs, in the order of the table in gdd.md. FINAL FROM THE FIRST SAVED FISH
--   Reveal.atCatch(genome)    -> the mask of a new fish, caught or hatched: its hardiness, its temperament, a sheen that shows and a
--       matched mark. genome: nil for one that nobody can read
--   Reveal.glints(genome)     -> whether it glints at night: it carries a mark. A Study changes nothing about that. No matched pair
--       does, for it shines by day as well (ns.Resident, UI/TankWindow.lua)
--   Reveal.knows(mask, trait) -> whether it is known. A name that is not in Reveal.TRAITS raises, for Reveal.study as well
--   Reveal.full(mask)         -> whether all twelve are
--   Reveal.hidden(mask)       -> the names of the hidden ones for the player to pick from: first in the helpers' order
--   Reveal.next(mask)         -> the trait that the ray seer, a dance or a visitor opens next: Growth, Bounty, Fertility, Tempo, then
--       Water affinity; nil after the last. They never open a hidden sheen or mark. A helper opens it as a free Study
--   Reveal.cost(trait, tier, rank, free) -> Glimmer. tier: the species'. rank: of the talent Lineage Lore
--   Reveal.study(r, trait, ctx) -> the price, which the caller takes out of the wallet, and the trait is known; or nil and the first
--       reason that holds, and then nothing has changed: "known", "unreadable" (nobody can read its traits) or "glimmer"
--       r = a resident's record. ctx = { glimmer = what is in the wallet, talents = { [talent id] = rank }, free = true or nil }
--   Reveal.evidence(look, maskA, maskB) -> the masks of its parents once a fry has hatched. look = what ns.Resident.facts or
--       .traits tells of the fry. A recessive look takes a copy from each parent, so it opens that trait of both
--   Reveal.preview(defs, a, b, ctx) -> the roe that two fish would have, or nil and "unreadable". a, b = their records.
--       ctx = { talents }. It has a line only for what is known of both, and one more for each rank of Bloodline Insight:
--       { growth, bounty = { low, mean, high }: sums of the copies, 0 to 18 and 0 to 8. low and high leave mutations out. The mean
--           counts them (K17), so for parents that are all alike it can stand up to 0.12 outside, never a whole one,
--         fertility = { [roe in a clutch] = chance }, tempo = { [hours that its growth takes more] = chance },
--         water, hardiness, temperament, sheen, mark = { [look] = chance }: the looks that ns.Genetics.express names }
--       chance = { odds = the exact ones, 0 to 1, percent = as the screen shows them }. A mutation that is all but impossible
--           has a chance as well, of 0 percent
local _, ns = ...

local Reveal = {}
ns.Reveal = Reveal

local floor, max, min = math.floor, math.max, math.min
local error, ipairs, pairs, tonumber, tostring = error, ipairs, pairs, tonumber, tostring

Reveal.TRAITS = { "growth1", "growth2", "growth3", "bounty1", "bounty2", "hardiness", "temperament", "sheen", "mark", "fertility",
  "tempo", "water" }

-- What a preview can tell, in the order in which helpers open it; then what they do not. TUNABLE: no document gives the sheen and
-- the mark a place in that order, so only the player's own Study opens them, or a fry.
-- parts: the traits that it adds up. value: the name that Genetics.express has for its number.
local LINES = {
  { name = "growth", helped = true, parts = { "growth1", "growth2", "growth3" } },
  { name = "bounty", helped = true, parts = { "bounty1", "bounty2" } },
  { name = "fertility", helped = true, value = "clutch" },
  { name = "tempo", helped = true, value = "tempoHours" },
  { name = "water", helped = true },
  { name = "sheen" }, { name = "mark" }, { name = "hardiness" }, { name = "temperament" },
}

-- What one rank of a talent gives: percent off a Study, lines more in a preview (docs/design/keepers-path.md:206-207).
local PER_RANK = { lineageLore = 10, bloodlineInsight = 1 }

local BIT, ORDER = {}, {}
for n, trait in ipairs(Reveal.TRAITS) do BIT[trait] = 2 ^ (n - 1) end
for _, line in ipairs(LINES) do
  line.traits = line.parts or { line.name }
  for _, trait in ipairs(line.traits) do ORDER[#ORDER + 1] = { trait = trait, helped = line.helped } end
end

local function rankOf(ctx, talent) return ctx.talents[talent] or 0 end

function Reveal.knows(mask, trait)
  local value = BIT[trait]
  if not value then error("Reveal: no trait " .. tostring(trait), 2) end
  return floor(mask / value) % 2 == 1
end

local function open(mask, trait) return Reveal.knows(mask, trait) and mask or mask + BIT[trait] end

-- What a look adds to a mask: a sheen that shows and a matched mark, each of which takes two copies.
local function see(mask, look)
  if look.sheen then mask = open(mask, "sheen") end
  if look.pair then mask = open(mask, "mark") end
  return mask
end

function Reveal.atCatch(genome) return see(open(open(0, "hardiness"), "temperament"), ns.Resident.traits(genome)) end

function Reveal.glints(genome) return ns.Resident.traits(genome).carrier end

function Reveal.next(mask)
  for _, row in ipairs(ORDER) do
    if row.helped and not Reveal.knows(mask, row.trait) then return row.trait end
  end
end

function Reveal.hidden(mask)
  local names = {}
  for _, row in ipairs(ORDER) do
    if not Reveal.knows(mask, row.trait) then names[#names + 1] = row.trait end
  end
  return names
end

function Reveal.full(mask) return #Reveal.hidden(mask) == 0 end

-- TUNABLE: no document says how a price is rounded. Down, in the player's favour.
function Reveal.cost(trait, tier, rank, free)
  if free then return 0 end
  local K21 = ns.K.K21
  local price = trait == "mark" and K21.mythicMark or K21.glimmerPerTier * tier
  return floor(price * (100 - rank * PER_RANK.lineageLore) / 100)
end

function Reveal.study(r, trait, ctx)
  if Reveal.knows(r.rev, trait) then return nil, "known" end
  if not ns.Genetics.deserialize(ns.Genes.defs, r.traits) then return nil, "unreadable" end
  local price = Reveal.cost(trait, ns.Species.of(r.item).tier, rankOf(ctx, "lineageLore"), ctx.free)
  if ctx.glimmer < price then return nil, "glimmer" end
  r.rev = open(r.rev, trait)
  return price
end

-- Now and then the copy is a mutation (K17), and the parent has none like it. Its trait opens all the same, and says so.
function Reveal.evidence(look, maskA, maskB) return see(maskA, look), see(maskB, look) end

local function isKnown(line, mask)
  for _, trait in ipairs(line.traits) do
    if not Reveal.knows(mask, trait) then return false end
  end
  return true
end

-- The two copies of one of the pairs that Genetics.predict names.
local function copiesOf(genotype) return genotype:match("^(.+)/(.+)$") end

-- The odds of a trait that shows as a number, by that number. genome: any one, whose copies of the trait it writes over, because
-- Genetics.express wants a whole genome.
local function numbers(defs, line, genome, genotypes)
  local odds = {}
  for genotype, chance in pairs(genotypes[line.name]) do
    genome[line.name] = { copiesOf(genotype) }
    local number = ns.Genetics.express(defs, genome)[line.value]
    odds[number] = (odds[number] or 0) + chance
  end
  return odds
end

-- It adds up the pairs of each part, for which Genetics.predict always has the odds. So it never needs the means that predict works
-- out for a whole trait, which are the only thing that its `unavailable` can name.
local function sums(line, parents, genotypes)
  local low, mean, high = 0, 0, 0
  for _, trait in ipairs(line.parts) do
    for _, genome in ipairs(parents) do
      local x, y = tonumber(genome[trait][1]), tonumber(genome[trait][2])
      low, high = low + min(x, y), high + max(x, y)
    end
    for genotype, chance in pairs(genotypes[trait]) do
      local x, y = copiesOf(genotype)
      mean = mean + (tonumber(x) + tonumber(y)) * chance
    end
  end
  return { low = low, mean = mean, high = high }
end

function Reveal.preview(defs, a, b, ctx)
  local Genetics = ns.Genetics
  local ga, gb = Genetics.deserialize(defs, a.traits), Genetics.deserialize(defs, b.traits)
  if not (ga and gb) then return nil, "unreadable" end
  local predicted, shown, extra = Genetics.predict(defs, ga, gb), {}, rankOf(ctx, "bloodlineInsight") * PER_RANK.bloodlineInsight

  local function tell(line)
    if line.parts then return sums(line, { ga, gb }, predicted.genotypes) end
    local chances = {}
    for look, odds in pairs(predicted.discrete[line.name] or numbers(defs, line, ga, predicted.genotypes)) do
      chances[look] = { odds = odds, percent = ns.Breeding.percent(odds) }
    end
    return chances
  end

  for _, line in ipairs(LINES) do
    if isKnown(line, a.rev) and isKnown(line, b.rev) then
      shown[line.name] = tell(line)
    elseif line.helped and extra > 0 then -- a whole line a rank: a single part of the Growth would show nothing
      shown[line.name], extra = tell(line), extra - 1
    end
  end
  return shown
end
