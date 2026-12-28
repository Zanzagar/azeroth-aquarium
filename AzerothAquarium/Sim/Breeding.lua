-- Breeding: two fish become a clutch of roe. Who may pair, how many roe, what they inherit, Frail, the parents' rest, the
-- guarantee for a look the player is after, and the mythic marks that appear in a matching chamber. Implements docs/design/owner-forks.md#decided-breeding-2026-12-01 (inherited traits
-- and mutations of two parents), #decided-played-hour-breeding-2026-12-07 (its clocks count played hours) and
-- #decided-ground-rules-2026-12-01 (bad-luck protection; Glimmer never buys better odds). The rules are docs/design/gdd.md:427-437.
-- Hatching, growing up and the Nursery's places are not here.
-- Pure: no WoW API, no clock. It writes only into the records and the state it is given; the caller answers for ns.readOnly.
--
-- fish = { id, r = the resident's record }. state = { nursery = the save's aquarium.nursery, pity = its pity }.
-- goal = { trait, look }: a trait of ns.Genes.defs that shows a look, and the look, such as { trait = "sheen", look = "Gleam" }.
-- ctx = { state, defs = ns.Genes.defs, seed = the account seed, played = the played seconds,
--   moods = { [id] = ns.Care.mood's answer }, chambers = the save's aquarium.chambers, free = free Nursery slots,
--   waiting = grown fry without a place, room = free places of display and Reserve together,
--   extras = { kelpTender = it is slotted, premiumFood = they had it }, talents = { [talent id] = rank },
--   mark = the mark that can appear in this chamber (K17), an allele of defs such as "Starlit" in the Twilight Grotto, or nil }
--   Breeding.newState()               -> the state of a new account
--   Breeding.canPair(a, b, ctx)       -> true, or nil and the first reason that holds: "same" fish, "species", "chamber" (not one, or
--       not in one), "young" (one is no adult), "unreadable" traits, "mood" (one is not Content), "resting" (or spawning),
--       "room" (display and Reserve are full), "waiting" (a grown fry is), "slot" (no free one)
--   Breeding.setGoal(state, goal)     the look the player is after, or nil for none. Another goal clears the count of misses.
--   Breeding.odds(defs, ga, gb, goal) -> the exact chance of the goal in each roe of two genomes, 0 to 1
--   Breeding.percent(odds)            -> those odds as the screen shows them, a whole number
--   Breeding.start(a, b, ctx)         -> spawn, XP, or nil and canPair's reason, and then nothing has changed. The save holds all
--       of it at once: the spawn at the end of state.nursery.clutch, its number, the guarantees' counts and the parents' rest.
--       spawn = { a, b = the parents' ids, gen = the roe's generation, item = their species, left = seconds until the roe are
--         ready, roe = { { traits, frail = true or nil, byPity = true or nil: only the guarantee gave it the goal,
--         mutated = true or nil: it has a mark that no parent gave it }, ... } }
--   Breeding.mythicLeft(state, talents) -> the roe without a mark until one is certain to take the chamber's, 1 for the next one.
--       For a tooltip, where alone it shows (gdd.md:194)
--   Breeding.tick(spawn, seconds, sulking, aquarium) -> whether the roe are ready. seconds: as far as the played clock went.
--       sulking: a parent sulks, which holds the spawn (K3). aquarium: the save's, because that holds the parents' rest as well.
local _, ns = ...

local Breeding = {}
ns.Breeding = Breeding

local floor, max, error, ipairs = math.floor, math.max, error, ipairs

-- TUNABLE: what no document gives. Provisional defaults.
Breeding.TUNABLE = {
  provisional = true,
  half = 0.5, -- added to the mean of the parents' clutches before it is cut to a whole number, so half a roe counts as one
  redraws = 400, -- for the roe that the guarantee gives. At 24.5 % a draw, 400 misses in a row are one case in 10^48
}

-- What one rank of a talent gives: a roe, played hours less of rest, a miss less for the goal and 25 roe less for the mark
-- (docs/design/keepers-path.md:204, :206, :208, :207).
local PER_RANK = { broodKeeper = 1, fondParents = 2, kindredSpawn = 1, mutationWatch = 25 }

local ADULT = 3 -- a resident's stage

function Breeding.newState() return { nursery = { clutch = {}, spawns = 0 }, pity = {} } end

local function talent(ctx, id) return (ctx.talents[id] or 0) * PER_RANK[id] end

-- Which roe without a mark is certain to take the chamber's, counted from the last one that did.
local function mythicWithin(ctx) return ns.K.K17.mythicGuaranteedBy - talent(ctx, "mutationWatch") end

local function genomeOf(fish, ctx) return ns.Genetics.deserialize(ctx.defs, fish.r.traits) end

function Breeding.canPair(a, b, ctx)
  local function both(test) return test(a) and test(b) end
  if a.id == b.id then return nil, "same" end
  if a.r.item ~= b.r.item then return nil, "species" end
  if a.r.at ~= b.r.at or not ctx.chambers[a.r.at] then return nil, "chamber" end
  if not both(function(fish) return fish.r.stage == ADULT end) then return nil, "young" end
  if not both(function(fish) return genomeOf(fish, ctx) end) then return nil, "unreadable" end
  if not both(function(fish) return ctx.moods[fish.id] == "content" end) then return nil, "mood" end
  if not both(function(fish) return (fish.r.restUntil or 0) <= ctx.played end) then return nil, "resting" end
  if ctx.room < 1 then return nil, "room" end
  if ctx.waiting > 0 then return nil, "waiting" end
  if ctx.free < 1 then return nil, "slot" end
  return true
end

function Breeding.setGoal(state, goal)
  local old = state.nursery.goal
  if old and goal and old.trait == goal.trait and old.look == goal.look then return end
  state.nursery.goal = goal and { trait = goal.trait, look = goal.look } or nil
  state.pity.breed = 0
end

function Breeding.odds(defs, ga, gb, goal)
  local looks = ns.Genetics.predict(defs, ga, gb).discrete[goal.trait]
  if not looks then error("Breeding: no look belongs to the trait " .. tostring(goal.trait), 2) end
  return looks[goal.look] or 0
end

function Breeding.percent(odds) return floor(odds * 100 + 0.5) end

-- K59's row of the kelp tender while it is slotted, else nil.
local function kelpTender(ctx)
  if not ctx.extras.kelpTender then return nil end
  for _, companion in ipairs(ns.K.K59.companions) do
    if companion.name == "Kelp tender" then return companion end
  end
end

-- How many roe: what the parents' fertility gives (K18), and one each for a talent, a companion and a food.
local function sizeOf(ga, gb, ctx)
  local function clutch(genome) return ns.Genetics.express(ctx.defs, genome).clutch end
  local tender = kelpTender(ctx)
  return floor((clutch(ga) + clutch(gb)) / 2 + Breeding.TUNABLE.half) + talent(ctx, "broodKeeper") + (tender and tender.roe or 0)
    + (ctx.extras.premiumFood and ns.K.K52.roe or 0)
end

local function secondsOf(ctx)
  local tender = kelpTender(ctx)
  return floor(ns.K.K18.hours * 3600 * (1 + (tender and tender.spawnTime or 0)) + 0.5)
end

-- The seconds a parent rests after the spawn (K18).
local function restOf(genome, ctx)
  local K18 = ns.K.K18
  local hours = ns.Resident.traits(genome).pair and K18.parentRestHoursMythicPair or K18.parentRestHours
  return (hours - talent(ctx, "fondParents")) * 3600
end

-- Whether they share a parent (K20). A wild fish has none that anybody knows.
local function areKin(r, other)
  local function isParent(id) return id ~= nil and (id == other.p1 or id == other.p2) end
  return isParent(r.p1) or isParent(r.p2)
end

-- K22 for one clutch, roe = its genomes. Returns the misses counted after it and, when the clutch is owed the goal, the roe that
-- takes the last one's place. Two carriers of a recessive look give a little under 25 %, because K17's mutation takes a share, so
-- the odds count as the screen shows them. draw() gives one more roe of the same parents.
local function favor(ctx, ga, gb, roe, draw)
  local defs, goal, misses, K22 = ctx.defs, ctx.state.nursery.goal, ctx.state.pity.breed or 0, ns.K.K22
  if not goal then return misses end
  local function isHit(genome) return ns.Genetics.express(defs, genome)[goal.trait] == goal.look end
  for _, genome in ipairs(roe) do
    if isHit(genome) then return 0 end
  end
  if Breeding.percent(Breeding.odds(defs, ga, gb, goal)) < Breeding.percent(K22.minOddsPerRoe) then return misses end
  if misses < K22.missedClutches - talent(ctx, "kindredSpawn") then return misses + 1 end
  for _ = 1, Breeding.TUNABLE.redraws do
    local genome = draw()
    if isHit(genome) then return 0, genome end
  end
  error("Breeding: the guarantee found no roe with the goal")
end

-- Whether defs know it, so that a wrong name fails with the first spawn there and not with the 500th roe.
local function isMark(defs, name)
  for _, locus in ipairs(defs.loci) do
    for _, allele in ipairs(locus.name == "mark" and locus.alleles or {}) do
      if allele == name then return name ~= "none" end
    end
  end
  return false
end

-- K17 for one clutch: a roe without a mark can take ctx.mark, in one copy. roe = its genomes, which it changes. Returns
-- { [the roe's place] = true } for those that took it, and the count after them. It is a rule beside the engine: as a rate in
-- ns.Genes it would count each of the two copies.
local function mutate(ctx, roe, rng)
  local count, mutated = ctx.state.pity.mythic, {}
  if not ctx.mark then return mutated, count end
  if not isMark(ctx.defs, ctx.mark) then error("Breeding: no mark " .. tostring(ctx.mark), 3) end
  local config, counters = { base = ns.K.K17.mythicMark, cap = mythicWithin(ctx) }, { mythic = count }
  for i, genome in ipairs(roe) do
    local hasNone = genome.mark[1] == "none" and genome.mark[2] == "none"
    if hasNone and ns.Rolls.pity.trial(rng, config, counters, "mythic") then
      genome.mark, mutated[i] = { "none", ctx.mark }, true
    end
  end
  return mutated, counters.mythic
end

-- A count can stand past the guarantee once the talent is learned: then the next roe is certain.
function Breeding.mythicLeft(state, talents)
  return max(1, mythicWithin({ talents = talents }) - (state.pity.mythic or 0))
end

-- Everything is rolled here and saved, so no reload brings another clutch (docs/design/gdd.md:264). The seed holds the number of
-- the spawn, so the same pair never has the same clutch again. All of it is worked out before the first thing is written.
function Breeding.start(a, b, ctx)
  local ok, why = Breeding.canPair(a, b, ctx)
  if not ok then return nil, why end
  local Rolls, defs, nursery, pity = ns.Rolls, ctx.defs, ctx.state.nursery, ctx.state.pity
  local ga, gb, number = genomeOf(a, ctx), genomeOf(b, ctx), nursery.spawns + 1
  local seed = Rolls.seedFrom("clutch", ctx.seed, number, a.id, b.id)
  -- Each purpose draws from a stream of its own: the guarantee's draws move no other roe.
  local function drawer(purpose)
    local rng = Rolls.newStream(Rolls.seedFrom(seed, purpose))
    return function() return ns.Genetics.cross(defs, ga, gb, rng) end
  end

  local genomes, draw = {}, drawer("roe")
  for i = 1, sizeOf(ga, gb, ctx) do genomes[i] = draw() end
  local misses, given = favor(ctx, ga, gb, genomes, drawer("goal"))
  if given then
    -- Where a mark can come, the goal's guarantee neither takes one away nor brings one, unless the mark is the goal.
    if ctx.mark and nursery.goal.trait ~= "mark" then given.mark = genomes[#genomes].mark end
    genomes[#genomes] = given
  end

  local mutated, unmarked = mutate(ctx, genomes, Rolls.newStream(Rolls.seedFrom(seed, "mythic")))

  local roe, frail = {}, areKin(a.r, b.r) or nil
  for i, genome in ipairs(genomes) do
    roe[i] = { traits = ns.Genetics.serialize(defs, genome), frail = frail, mutated = mutated[i] }
  end
  if given then roe[#roe].byPity = true end
  local gen = max(a.r.gen or 1, b.r.gen or 1) + 1 -- a wild fish has none saved: it is the first of its line
  local spawn = { a = a.id, b = b.id, gen = gen, item = a.r.item, left = secondsOf(ctx), roe = roe }
  local xp = ns.Species.of(spawn.item).seasonal and 0 or ns.K.K28.spawn -- a seasonal fish has no power (the ground rules)
  local ready = ctx.played + spawn.left
  local restA, restB = ready + restOf(ga, ctx), ready + restOf(gb, ctx)

  nursery.spawns, nursery.clutch[#nursery.clutch + 1], pity.breed, pity.mythic = number, spawn, misses, unmarked
  a.r.restUntil, b.r.restUntil = restA, restB -- from now on, so that neither starts another spawn during this one
  return spawn, xp
end

-- The record of a fish, also of one that was released and can still come back (K60), or nil once it is gone for good.
local function recordOf(aquarium, id)
  for _, row in ipairs(aquarium.released) do
    if row.id == id then return row.r end
  end
  return aquarium.residents[id]
end

function Breeding.tick(spawn, seconds, sulking, aquarium)
  if spawn.left > 0 and sulking then
    for _, id in ipairs({ spawn.a, spawn.b }) do
      local r = recordOf(aquarium, id)
      if r and r.restUntil then r.restUntil = r.restUntil + seconds end
    end
  elseif spawn.left > 0 then
    spawn.left = max(0, spawn.left - seconds)
  end
  return spawn.left == 0
end
