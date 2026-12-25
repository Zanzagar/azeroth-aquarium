-- The Keep rule: whether a catch stays, where it goes and why. Pure: it decides, and its caller acts.
-- Implements docs/design/owner-forks.md#decided-keep-rule-2026-12-01: the rule decides at catch time, and ordinary repeats
-- are restocked. The rules are docs/design/gdd.md:222 (K43) and :277-281. Nothing asks per fish and no catch waits
-- (docs/design/living-barrel.md section 8).
local _, ns = ...

local KeepRule = {}
ns.KeepRule = KeepRule

local RARE = 3 -- its place in K14's tiers

-- Why a fish is worth a place, or nil. The first that holds, in K43's order.
local function reasonFor(fish, free)
  local firsts = fish.firsts
  return firsts.species and "species" or firsts.grade and "grade" or firsts.sheen and "sheen"
    or fish.q >= RARE and "rare" or fish.lunker and "lunker"
    or free.display > 0 and "slot" or nil
end

-- THE OPEN CASE: a fish worth keeping, and no place free in the tank or the Reserve. The owner has not yet said what
-- becomes of it (docs/design/milestone-readiness.md:35-37), and this function is the one place his answer changes. Until
-- then the fish is restocked, with a line of its own. That takes nothing he owns: a restocked catch was never owned
-- (docs/design/gdd.md:279, which the owner confirmed), and no fish makes way for it (gdd.md:313).
function KeepRule.whenFull(_, reason)
  return { action = "restock", reason = "full", wanted = reason }
end

-- fish = { firsts = { species, grade, sheen }, q, lunker }, free = { display, reserve }: open places. mode: "all" keeps every
-- fish, and any other word is the rule. Returns { action = "display", "reserve" or "restock", reason, wanted }.
function KeepRule.decide(fish, free, mode)
  local reason = mode == "all" and "all" or reasonFor(fish, free)
  if not reason then return { action = "restock", reason = "repeat" } end
  if free.display > 0 then return { action = "display", reason = reason } end
  if free.reserve > 0 then return { action = "reserve", reason = reason } end
  return KeepRule.whenFull(fish, reason)
end
