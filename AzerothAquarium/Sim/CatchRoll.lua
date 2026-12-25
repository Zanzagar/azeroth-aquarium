-- One confirmed fish becomes one seeded, repeatable roll: grade, weight, wild traits and quality.
-- Implements docs/design/owner-forks.md#decided-ground-rules-2026-12-01 (visible bad-luck protection, and no bought odds).
-- The rules are docs/design/gdd.md:192-194 (K13 to K15), :220 (K41), :228 (K49), :264 and :271, and
-- docs/design/living-barrel.md sections 6 and 7.
-- Pure: no WoW API, no clock. Only the pity table it is given is written to; its caller answers for ns.readOnly.
--   CatchRoll.roll(facts, pity, alter) -> roll
--       facts = { character, item, time, n, slot, map }: strings and whole numbers. item: the ID as caught. n: the account
--         catch number. slot: nil counts as 0.
--       pity: the save's counters (ns.Pity), or nil: then every chance is the natural one and nothing is forced.
--       alter(genome, seed) -> genome: optional, a change to the wild genome. The sheen is rolled after it, on a copy.
--       roll = { item = speciesID, caught = facts.item, bloated, unknown, home, grade = 1 to 7, w = hundredths of a pound,
--         traits, sheen = nil, "Opaline", "Gleam" or "Ghost", hardy, temperament, lunker, q, score, parts,
--         forced = nil or { prize = true, ... }: the ns.Pity ids of the guarantees that made it what it is. One that a
--         later step replaced is not among them }
--
-- Another client can work the same roll out from the facts, as long as `forced` is nil and there was no alter. So this
-- is part of the algorithm: seed = Rolls.seedFrom(character, item, time, n, slot); each purpose draws from its own
-- stream, Rolls.newStream(Rolls.seedFrom(seed, purpose)), in this order:
--   "grade"      the Prize trial, then the place in the band it gives. That one number is grade and weight at once.
--   "genome"     Genetics.newGenome. The sheen pair it draws is replaced.
--   "sheen"      the sheen trial, then which pair, in the order of sheenPairs().
--   "lunker"     in home water only: the trial, then the weight.
--   "legendary"  with pity only, below 13 points: the guarantee, then the weight.
local _, ns = ...

local CatchRoll = {}
ns.CatchRoll = CatchRoll

local Rolls = ns.Rolls
local floor, error, next = math.floor, error, next

-- TUNABLE: a rule that no document gives. K15 guarantees a Legendary and does not say which one. A Colossal Ghost is the
-- only one that needs neither a Lunker nor a mythic pair (docs/design/gdd.md:307). A Lunker stays one, and becomes a Ghost.
CatchRoll.TUNABLE = {
  provisional = true,
  legendary = { grade = 6, sheen = "Ghost" },
}

local PRIZE, LUNKER = 5, 7 -- grades (ns.Resident.GRADES)
local LEGENDARY = 5 -- its place in K14's tiers

-- Where each grade but the first begins on [0, 1): 0.15, 0.40, 0.70, 0.92, 0.98 (K13). Rounded, because a plain sum of
-- the odds misses 0.92 by one bit.
local function gradeCuts()
  local odds, cuts, sum = ns.K.K13.odds, {}, 0
  for i = 1, #odds - 1 do
    sum = floor((sum + odds[i]) * 1e6 + 0.5) / 1e6
    cuts[i] = sum
  end
  return cuts
end

-- A whole number of hundredths, skewed towards lo. A plain product and not Rolls.skewed, whose pow can differ in the last
-- bit between platforms, so that every client gets the same number. Hence no exponent but 2.
local function weigh(species, u)
  if ns.Species.SKEW ~= 2 then error("CatchRoll: the weight's exponent must be 2") end
  return floor(species.lo + (species.hi - species.lo) * (u * u) + 0.5)
end

-- The two copies a wild fish can carry, by their wild shares (K49): the pairs that show a sheen, or those that do not.
local function sheenPairs(shown)
  local gleam, ghost = ns.K.K49.gleamCopy, ns.K.K49.ghostCopy
  local plain = 1 - gleam - ghost
  if shown then
    return { { "Gleam", "Gleam", share = gleam * gleam }, { "Ghost", "Ghost", share = ghost * ghost },
      { "Gleam", "Ghost", share = 2 * gleam * ghost } }
  end
  return { { "Plain", "Plain", share = plain * plain }, { "Plain", "Gleam", share = 2 * plain * gleam },
    { "Plain", "Ghost", share = 2 * plain * ghost } }
end

function CatchRoll.roll(facts, pity, alter)
  local species, bloated, known = ns.Species.of(facts.item)
  local home = ns.Pages.isHome(facts.map, species.id)
  local seed = Rolls.seedFrom(facts.character, facts.item, facts.time, facts.n, facts.slot or 0)
  local odds, cuts = ns.K.K13.odds, gradeCuts()
  local forced = {}

  local function stream(purpose) return Rolls.newStream(Rolls.seedFrom(seed, purpose)) end
  local function trial(rng, id)
    local hit, byPity = ns.Pity.trial(rng, pity, id, species.id, facts.n)
    if byPity then forced[id] = true end
    return hit
  end
  -- What the roll `id` gave makes way for something better: its counter starts again, and it forced nothing.
  local function replace(id)
    ns.Pity.reset(pity, id, species.id)
    forced[id] = nil
  end

  local rng = stream("grade")
  local hit, v = trial(rng, "prize"), rng()
  local from = cuts[PRIZE - 1]
  local u = hit and from + (odds[PRIZE] + odds[PRIZE + 1]) * v or from * v
  local _, grade = Rolls.grade(u, cuts, ns.K.K13.grades)
  local w = weigh(species, u)

  local genome = ns.Genetics.newGenome(ns.Genes.defs, stream("genome"), { freq = ns.Genes.frequencies(species.water) })
  if alter then genome = ns.Util.shallowCopy(alter(genome, seed)) end
  rng = stream("sheen")
  local _, pair = Rolls.pick(rng, sheenPairs(trial(rng, "sheen")), "share")
  genome.sheen = { pair[1], pair[2] }

  local lunker = false
  if home then
    rng = stream("lunker")
    lunker = trial(rng, "lunker")
  end
  if lunker then
    local least, most = ns.K.K41.weightMult[1], ns.K.K41.weightMult[2]
    grade, w = LUNKER, floor(species.hi * (least + (most - least) * rng()) + 0.5)
    replace("prize")
  end

  local function judge()
    local look = ns.Resident.traits(genome)
    look.grade, look.bloated = grade, bloated
    return look, ns.Resident.quality(look)
  end
  local look, q, score, parts = judge()
  if q == LEGENDARY then
    ns.Pity.reset(pity, "legendary")
  elseif pity then
    rng = stream("legendary")
    if trial(rng, "legendary") then
      local made = CatchRoll.TUNABLE.legendary
      if not lunker then grade, w = made.grade, weigh(species, cuts[made.grade - 1] + odds[made.grade] * rng()) end
      genome.sheen = { made.sheen, made.sheen }
      replace("prize")
      replace("sheen")
      look, q, score, parts = judge()
    end
  end

  return { item = species.id, caught = facts.item, bloated = bloated, unknown = not known, home = home, grade = grade, w = w,
    traits = ns.Genetics.serialize(ns.Genes.defs, genome), sheen = look.sheen, hardy = look.hardy,
    temperament = look.temperament, lunker = lunker, q = q, score = score, parts = parts,
    forced = next(forced) and forced or nil }
end
