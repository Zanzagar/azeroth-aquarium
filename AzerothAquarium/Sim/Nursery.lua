-- The Nursery: room for the young, which roe of a clutch hatch, and how a fry grows up. It sells the Reserve's places as well.
-- Implements docs/design/owner-forks.md#decided-keep-rule-2026-12-01: "Unhatched roe are restocked the same way" as ordinary
-- repeats. So a roe is nobody's fish until it hatches, and a fry that has hatched leaves only by the player's own act. The rules
-- are docs/design/gdd.md:430 and :435-439; the numbers K4, K11, K23, K24 and K28.
-- And #decided-played-hour-breeding-2026-12-07: growth counts played hours of care (docs/design/gdd.md:413, :431 and :437; K5,
-- K13, K19, K28, K41 and K52).
-- How a clutch comes about is Sim/Breeding.lua's.
-- Pure: no WoW API, no clock, no rolls. It writes only into the aquarium it is given; the caller answers for ns.readOnly.
--
-- aq = the save's aquarium, with aq.nursery = Nursery.newState(). hasCask: Brookwater has the Banded Cask or a later frame.
-- talents = { [talent id] = rank }.
--   Nursery.newState()                  -> the `nursery` of a new account. slots: how many were bought
--   Nursery.slots(aq, hasCask, talents) -> how many slots there are: none before the Cask
--   Nursery.used(aq)                    -> how many are in use: one by each pending clutch, however many roe it has, and one by
--       each fry
--   Nursery.reserve(aq, talents)        -> how many places the Reserve has. aq.reserve.slots holds only the free and the bought
--       ones, so that a talent that is taken back leaves no trace in the save
--   Nursery.nextSlot(aq), Nursery.nextReserve(aq) -> the price of the next purchase, or nil after the last one
--   Nursery.buy(aq, which, glimmer, hasCask) -> the price, or nil and "cask" (a slot has to wait for the first one), "max" or
--       "glimmer", and then nothing has changed. which = "nursery", one slot, or "reserve", ten places. glimmer: what is in the
--       wallet. The caller takes the price out of it.
--   Nursery.hatch(aq, clutchIndex, picks, ctx) -> fry, restocked, pay, or nil and the first reason that holds, and then nothing
--       has changed: "gone" (no such clutch), "early" (its roe are not ready), "pick" (a roe that is not there, or one picked
--       twice), "slot" (more than may hatch), "id" (the save has no sound id left for each: only one changed by hand gets there)
--       picks: the places of the roe in the clutch, as a list; none is allowed. All others are restocked, and the clutch is over.
--       ctx = { hasCask, talents, played = the played seconds }
--       fry = { { id, r = the new resident's record }, ... } and restocked = { { item = its species, traits }, ... }, both in the
--       order of the roe. The fry live in the save already; the caller logs the restocked ones.
--       pay = { glimmer, xp }, for the caller to give.
--
-- r = a fry's record. kind = "premiumFood" (K52) or "swiftFry", the talent (docs/design/keepers-path.md:205).
--   Nursery.care(r, seconds, mood)  adds care. seconds: as far as the played clock went. mood: ns.Care.mood's answer
--   Nursery.boost(r, kind)       -> whether the fry took it: each gives two hours of growth, once, and none to a fish that is grown.
--       The caller knows whether the player has the talent, and takes the food
--   Nursery.tempoHours(r)        -> the hours that its tempo adds, -2 to 2. No window may show them (docs/design/gdd.md:420)
--   Nursery.stage(r, tempoHours) -> 1 fry, 2 juvenile or 3 grown. At 3 the caller calls mature(): until then the save says 2
--   Nursery.mature(r)            -> { grade, w, q, xp }, saved but for the XP, which the caller gives and which is 0 at any later
--       time; or nil and "young", and then nothing has changed. A fish that was grown before stays as it is
--   Nursery.waiting(aq)          -> { { id, r }, ... }, ascending: the grown fry that have no place yet
--   Nursery.settle(r, free)      -> "display", "reserve" or nil: where a waiting fry has moved to. nil: it stays where it is.
--       free = { display, reserve }: open places, as ns.KeepRule takes them. One call takes one of them, so count them again
local _, ns = ...

local Nursery = {}
ns.Nursery = Nursery

local floor, max, min, error, ipairs, tostring = math.floor, math.max, math.min, error, ipairs, tostring

-- TUNABLE: what no document gives. Provisional defaults.
Nursery.TUNABLE = {
  provisional = true,
  -- A bred fish has its grade only when it is grown (docs/design/gdd.md:413), and Resident.check wants one of every fish. Until
  -- then a fry has the lowest, and weighs what the lightest of its species does.
  fryGrade = 1,
  -- A fish whose traits nobody can read grows like the middle one, as its traits are plain ones in ns.Resident.TUNABLE.plain.
  plain = { percentile = 0.5, tempoHours = 0 },
}

local FRY, JUVENILE, ADULT = 1, 2, 3 -- a resident's stages
-- In a resident's flags, after R1's 1, 2 and 4 (docs/design/living-barrel.md section 7).
local FRAIL, FOOD, SWIFT, PAID = 8, 16, 32, 64
local BOOSTS = { premiumFood = FOOD, swiftFry = SWIFT }

-- What one rank of a talent gives: minutes of a fry's first meal, hours of growth once a fry, a slot, places in the Reserve
-- (docs/design/keepers-path.md:204-207).
local PER_RANK = { carefulNetting = 10, swiftFry = 2, nurseryWing = 1, reserveKeeper = 5 }

local function talent(talents, id) return (talents[id] or 0) * PER_RANK[id] end

function Nursery.newState()
  local nursery = ns.Breeding.newState().nursery
  nursery.slots = 0
  return nursery
end

function Nursery.slots(aq, hasCask, talents)
  if not hasCask then return 0 end
  return ns.K.K23.withBandedCask + aq.nursery.slots + talent(talents, "nurseryWing")
end

function Nursery.used(aq) return #aq.nursery.clutch + #ns.Aquarium.ids(aq, "nursery") end

function Nursery.reserve(aq, talents) return aq.reserve.slots + talent(talents, "reserveKeeper") end

function Nursery.nextSlot(aq) return ns.K.K23.costs[aq.nursery.slots + 1] end

function Nursery.nextReserve(aq)
  local K24 = ns.K.K24
  return K24.costs[floor((aq.reserve.slots - K24.free) / K24.step) + 1]
end

local OFFERS = {
  nursery = { price = Nursery.nextSlot, give = function(aq) aq.nursery.slots = aq.nursery.slots + 1 end },
  reserve = { price = Nursery.nextReserve, give = function(aq) aq.reserve.slots = aq.reserve.slots + ns.K.K24.step end },
}

function Nursery.buy(aq, which, glimmer, hasCask)
  local offer = OFFERS[which]
  if not offer then error("Nursery: not on sale: " .. tostring(which), 2) end
  if which == "nursery" and not hasCask then return nil, "cask" end
  local price = offer.price(aq)
  if not price then return nil, "max" end
  if glimmer < price then return nil, "glimmer" end
  offer.give(aq)
  return price
end

-- How many roe of one clutch may hatch: one for each free slot, and one for the clutch's own, which it has even while a respec
-- (K55) leaves fewer slots than are in use. So after a hatch no more are in use than there are, or than there were before.
local function room(aq, ctx)
  local slots = Nursery.slots(aq, ctx.hasCask, ctx.talents)
  return max(min(slots, 1), slots - Nursery.used(aq) + 1)
end

-- The record of a roe that hatches. Its quality is the one its card adds up, from the traits that show already.
local function newFry(clutch, roe, ctx)
  local r = ns.Resident.new({ item = clutch.item, grade = Nursery.TUNABLE.fryGrade, w = ns.Species.of(clutch.item).lo, q = 1,
    traits = roe.traits, forced = roe.byPity }, "nursery", {})
  r.stage, r.p1, r.p2, r.gen = FRY, clutch.a, clutch.b, clutch.gen
  r.q = ns.Resident.facts(r).q
  if roe.frail then r.flags = r.flags + FRAIL end
  ns.Care.arrive(r, ctx.played)
  r.fedUntil = r.fedUntil + talent(ctx.talents, "carefulNetting") * 60
  return r
end

-- All of it is worked out before the first thing is written. Aquarium.repair keeps nextId above every id there is.
function Nursery.hatch(aq, clutchIndex, picks, ctx)
  local clutch, picked, count = aq.nursery.clutch[clutchIndex], {}, 0
  if not clutch then return nil, "gone" end
  if clutch.left > 0 then return nil, "early" end
  for _, i in ipairs(picks) do
    if not clutch.roe[i] or picked[i] then return nil, "pick" end
    picked[i], count = true, count + 1
  end
  if count > room(aq, ctx) then return nil, "slot" end
  if aq.nextId + count >= 2 ^ 53 then return nil, "id" end

  local fry, restocked, id = {}, {}, aq.nextId
  for i, roe in ipairs(clutch.roe) do
    if picked[i] then
      fry[#fry + 1], id = { id = id, r = newFry(clutch, roe, ctx) }, id + 1
    else
      restocked[#restocked + 1] = { item = clutch.item, traits = roe.traits }
    end
  end
  local K11, K28 = ns.K.K11, ns.K.K28
  local hatchXP = ns.Species.of(clutch.item).seasonal and 0 or K28.hatch -- a seasonal fish has no power (the ground rules)
  local pay = { glimmer = #restocked * K11.restockGlimmer, xp = #restocked * K28.restock + #fry * hatchXP }

  table.remove(aq.nursery.clutch, clutchIndex)
  aq.nextId = id
  for _, fish in ipairs(fry) do aq.residents[fish.id] = fish.r end
  return fry, restocked, pay
end

local function has(r, flag) return floor(r.flags / flag) % 2 == 1 end

-- How far it has grown: the hours of its care, and those that its boosts gave it.
local function grownHours(r)
  return r.careSec / 3600 + (has(r, FOOD) and ns.K.K52.growthHours or 0) + (has(r, SWIFT) and PER_RANK.swiftFry or 0)
end

-- A fry becomes a juvenile here, whatever its tempo.
local function grow(r)
  if r.stage == FRY and grownHours(r) >= ns.K.K19.juvenileAfterHours then r.stage = JUVENILE end
end

function Nursery.care(r, seconds, mood)
  ns.Care.step(r, mood, seconds)
  grow(r)
end

-- It is not refused for a fry of the fastest tempo that has the other one, though it cannot gain by it: see Nursery.stage. To
-- say so would tell its tempo, which is hidden.
function Nursery.boost(r, kind)
  local flag = BOOSTS[kind]
  if not flag then error("Nursery: no boost " .. tostring(kind), 2) end
  if has(r, flag) or Nursery.stage(r, Nursery.tempoHours(r)) == ADULT then return false end
  r.flags = r.flags + flag
  grow(r)
  return true
end

-- TUNABLE, no document says it: no boost saves the first two hours of care. Without that a fry of the fastest tempo with both
-- boosts would hatch grown. So nobody skips the juvenile stage.
function Nursery.stage(r, tempoHours)
  local K19 = ns.K.K19
  local first = K19.juvenileAfterHours
  local isDue = r.careSec >= first * 3600 and grownHours(r) >= first + K19.adultAfterMoreHours + tempoHours
  return isDue and ADULT or r.stage
end

-- The grade and the weight of the wild fish at this place, 0 to 1. ns.CatchRoll works both out for a catch, but in functions of
-- its own that nobody can call. A Lunker is never among them (K41).
local function gradeAt(percentile)
  local odds, from = ns.K.K13.odds, 0
  for grade = 1, #odds - 1 do
    from = from + odds[grade]
    if percentile < from then return grade end
  end
  return #odds
end

local function weightAt(species, percentile)
  return floor(species.lo + (species.hi - species.lo) * percentile ^ ns.Species.SKEW + 0.5)
end

-- What no card shows of a fish: its place among wild fish by weight, and the hours its tempo adds.
local function hiddenOf(r)
  local defs = ns.Genes.defs
  local genome = ns.Genetics.deserialize(defs, r.traits)
  return genome and ns.Genetics.express(defs, genome) or Nursery.TUNABLE.plain
end

function Nursery.tempoHours(r) return hiddenOf(r).tempoHours end

function Nursery.mature(r)
  local xp = 0
  if r.stage ~= ADULT then
    local hidden, species = hiddenOf(r), ns.Species.of(r.item)
    if Nursery.stage(r, hidden.tempoHours) ~= ADULT then return nil, "young" end
    r.stage, r.grade, r.w = ADULT, gradeAt(hidden.percentile), weightAt(species, hidden.percentile)
    r.q = ns.Resident.facts(r).q
    if not has(r, PAID) then
      r.flags = r.flags + PAID
      xp = species.seasonal and 0 or ns.K.K28.fryGrowsUp -- a seasonal fish has no power (the ground rules)
    end
  end
  return { grade = r.grade, w = r.w, q = r.q, xp = xp }
end

function Nursery.waiting(aq)
  local grown = {}
  for _, id in ipairs(ns.Aquarium.ids(aq, "nursery")) do
    local r = aq.residents[id]
    if r.stage == ADULT then grown[#grown + 1] = { id = id, r = r } end
  end
  return grown
end

-- It keeps its meal: it had moods of its own in the Nursery, so it is no new arrival (K4).
function Nursery.settle(r, free)
  if r.at ~= "nursery" or r.stage ~= ADULT then return nil end
  local place = free.display > 0 and "display" or free.reserve > 0 and "reserve" or nil
  if place then r.at = place == "display" and "brook" or place end
  return place
end
