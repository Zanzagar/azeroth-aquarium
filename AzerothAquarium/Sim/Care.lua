-- Care: meals, moods and hours of care. Pure. r is a saved resident, and now is the played clock in seconds, so nothing here
-- goes on while the player is away, in an instance or logged out.
-- Implements docs/design/owner-forks.md#decided-fish-care-2026-12-01: "Never die; neglect = sulk". Nothing here takes a fish
-- away or lowers what it is: a mood is worked out from two saved times, and only these functions write to a fish, into
-- fedUntil, makeUntil and careSec alone. The rules are docs/design/gdd.md:180-184 (K1-K5) and :317-327.
-- The caller answers for ns.readOnly, and brings only fish on display: one in the Reserve has no needs (gdd.md:313).
local _, ns = ...

local Care = {}
ns.Care = Care

-- Longest saved meal, in played minutes. Hearty Rations at full rank extends a Hardy fish's meal (K1) before
-- premium food adds its time (K52). The fish keeps that meal even after a respec.
function Care.longest()
  local K1, share = ns.K.K1, 0
  for _, node in ipairs(ns.TalentsData.nodes) do
    if node.effect == "mealShare" then
      share = node.ranks * node.perRank
      break
    end
  end
  return (K1.mealMin + K1.hardyDeltaMin) * (1 + share) + ns.K.K52.fedMin
end

-- "content", "making" (up, after a sulk), "peckish" or "sulking", and the seconds left of it. A sulk has no end but a meal.
-- Out of a damaged save the two times can lie anywhere: the seconds are never more than the longest meal can give.
function Care.mood(r, now)
  if now < r.fedUntil then
    local fed = r.fedUntil - now
    if now < r.makeUntil then return "making", math.min(r.makeUntil - now, fed, ns.K.K3.makingUpMin * 60) end
    return "content", math.min(fed, Care.longest() * 60)
  end
  local sulksAt = r.fedUntil + ns.K.K2.peckishMin * 60
  if now < sulksAt then return "peckish", sulksAt - now end
  return "sulking"
end

-- The share of its Glimmer a fish makes in this mood.
function Care.output(mood)
  if mood == "content" then return 1 end
  if mood == "making" then return ns.K.K3.makingUpProduction end
  return mood == "peckish" and ns.K.K2.production or ns.K.K3.production
end

-- A fish comes into the tank fed (K4).
-- TUNABLE, no document says it: one that comes in from the Reserve does too, whatever its mood was when it left
-- (docs/design/living-barrel.md section 6).
function Care.arrive(r, now)
  r.fedUntil, r.makeUntil = now + ns.K.K4.fedMin * 60, 0
end

-- One free meal of basic food (docs/design/owner-forks.md#decided-food-pantry-2026-12-01), 30 minutes longer for a Hardy fish
-- and shorter for a Delicate one (K1). Returns whether the fish was hungry.
-- TUNABLE, no document says it: a fish that is fed is left alone, so nobody can feed ahead (living-barrel.md section 6).
function Care.feed(r, now, hardy)
  local K1, mood = ns.K.K1, Care.mood(r, now)
  if mood ~= "peckish" and mood ~= "sulking" then return false end
  r.fedUntil = now + (K1.mealMin + (hardy and K1.hardyDeltaMin or K1.delicateDeltaMin)) * 60
  r.makeUntil = mood == "sulking" and now + ns.K.K3.makingUpMin * 60 or 0
  return true
end

-- One click on Feed all. list = { { r =, hardy = }, ... }, counts = the saved counts. Returns { fed = how many fish, xp }.
-- A click that feeds anyone pays K28's XP for feeding, up to its limit in a played hour. The caller gives it to the Keeper.
function Care.feedAll(list, now, counts)
  local fed, xp = 0, 0
  for _, fish in ipairs(list) do
    if Care.feed(fish.r, now, fish.hardy) then fed = fed + 1 end
  end
  if fed > 0 then
    local K28, hour = ns.K.K28, math.floor(now / 3600)
    if counts.feedHour ~= hour then counts.feedHour, counts.feedXP = hour, 0 end
    if counts.feedXP < K28.feedingPerHourMax then xp = K28.feeding end
    counts.feedXP = counts.feedXP + xp
  end
  return { fed = fed, xp = xp }
end

-- Counts sec seconds of care, unless the fish sulks (K5). They are seconds of the care clock: 20 for each real one under
-- /aquarium fast.
function Care.step(r, mood, sec)
  if mood ~= "sulking" then r.careSec = r.careSec + sec end
end
