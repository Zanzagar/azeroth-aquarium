-- The Nursery: room for the young, and which roe of a clutch hatch. It sells the Reserve's places as well.
-- Implements docs/design/owner-forks.md#decided-keep-rule-2026-12-01: "Unhatched roe are restocked the same way" as ordinary
-- repeats. So a roe is nobody's fish until it hatches, and a fry that has hatched leaves only by the player's own act. The rules
-- are docs/design/gdd.md:430 and :435-439; the numbers K4, K11, K23, K24 and K28.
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
}

local FRY = 1 -- a resident's stage
local FRAIL = 8 -- in a resident's flags, after R1's 1, 2 and 4 (docs/design/living-barrel.md section 7)

-- What one rank of a talent gives: minutes of a fry's first meal, a slot, places in the Reserve (docs/design/keepers-path.md:204,
-- :206, :207).
local PER_RANK = { carefulNetting = 10, nurseryWing = 1, reserveKeeper = 5 }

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
  local pay = { glimmer = #restocked * K11.restockGlimmer, xp = #restocked * K28.restock + #fry * K28.hatch }
  if ns.Species.of(clutch.item).seasonal then pay = { glimmer = 0, xp = 0 } end -- it has no power (the ground rules)

  table.remove(aq.nursery.clutch, clutchIndex)
  aq.nextId = id
  for _, fish in ipairs(fry) do aq.residents[fish.id] = fish.r end
  return fry, restocked, pay
end
