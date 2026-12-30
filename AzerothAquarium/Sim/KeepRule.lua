-- The Keep rule: whether a catch stays, where it goes and why. Pure: it decides, and its caller acts.
-- Implements docs/design/owner-forks.md#decided-keep-rule-2026-12-01: the rule decides at catch time, and ordinary repeats
-- are restocked. The rules are docs/design/gdd.md:222 (K43) and :277-281. Nothing asks per fish and no catch waits
-- (docs/design/living-barrel.md section 8).
local _, ns = ...

local KeepRule = {}
ns.KeepRule = KeepRule

local HEFTY = 4 -- K13. First evening 2E, owner-forks.md (December 29).
local RARE = 3 -- its place in K14's tiers

-- Why a fish is worth a place, or nil. The first that holds, in K43's order.
local function reasonFor(fish, free)
  local firsts = fish.firsts
  local grade = firsts.grade and (free.display > 0 or fish.grade >= HEFTY)
  return firsts.species and "species" or grade and "grade" or firsts.sheen and "sheen"
    or fish.q >= RARE and "rare" or fish.lunker and "lunker" or fish.rumour and "rumour"
    or free.display > 0 and "slot" or nil
end

-- A fish worth keeping, and no place free in the tank or the Reserve: it is restocked, with a line of its own
-- (docs/design/owner-forks.md#decided-small-answers-2026-12-25). That takes nothing the player owns: a restocked catch was never
-- owned (docs/design/gdd.md:279), and no fish makes way for it (gdd.md:313). This function is the one place that says so.
function KeepRule.whenFull(_, reason)
  return { action = "restock", reason = "full", wanted = reason }
end

-- fish = { firsts = { species, grade, sheen }, grade, q, lunker, rumour }, free = { display, reserve }: open places. rumour: what
-- ns.Legends.wants says, or nil for no. mode: "all" keeps every fish, and any other word is the rule. Returns { action = "display",
-- "reserve" or "restock", reason, wanted }.
function KeepRule.decide(fish, free, mode)
  local reason = mode == "all" and "all" or reasonFor(fish, free)
  if not reason then return { action = "restock", reason = "repeat" } end
  if free.display > 0 then return { action = "display", reason = reason } end
  if free.reserve > 0 then return { action = "reserve", reason = reason } end
  return KeepRule.whenFull(fish, reason)
end
