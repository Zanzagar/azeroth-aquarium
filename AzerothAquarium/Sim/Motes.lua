-- Production as motes, and the floor they lie on until the player takes them. Pure.
-- Implements docs/design/brief.md#decided-brief-2026-12-01, point 2: the core loop of a virtual tank, its mechanics only. The
-- rules are docs/design/gdd.md:188 (K9), :216 (K37), :230 (K51) and :343. Shapes: docs/design/living-barrel.md sections 1, 5 and 11.
-- chamber is the saved { level, floor, part }. A mote is on its floor from the second it is shed, so nothing that happens to
-- the window or the client can lose one. flight is only the chance to click it: a list { { id, from, value, left }, ... }
-- that the caller keeps in memory, one for the whole session, and never saves. It begins as {}. A mote is in it only while the
-- water that shows it is open (settle): so what the player sees lying there is what a sweep takes, in a pause too.
-- Nothing here pays the wallet: the caller does, and it answers for ns.readOnly. Only shed(), click() and sweep() write to
-- the save.
local _, ns = ...

local Motes = {}
ns.Motes = Motes

-- TUNABLE: numbers that no document gives. Provisional defaults.
Motes.TUNABLE = {
  provisional = true,
  ownPerGlimmer = 30, -- a tier I fish makes 30 an hour (K6) and sheds motes of 1; one of 150 or more sheds K51's largest
  flightSec = 8, -- long enough to see a mote and click it, short enough that few are in the water at once
}

local GLIMMER = 3600000 -- units, as ns.Production.rates counts them (living-barrel.md section 1, acc)

-- Rounds down. An own rate has at most four decimals, and floating point can put a sum of them just below a whole number.
local function whole(v) return math.floor(v + 1e-6) end

-- What one mote is worth, in Glimmer. own: what its fish makes in an hour, without mood or bonuses (Production.own).
function Motes.value(own)
  local K51 = ns.K.K51
  return math.max(K51.min, math.min(K51.max, whole(own / Motes.TUNABLE.ownPerGlimmer)))
end

-- What the floor holds before shedding pauses (K9). owns: the own rate of each fish on display.
-- TUNABLE, no document says it: moods and bonuses do not count, so neither hunger nor the end of a trip shrinks it.
function Motes.cap(owns)
  local sum = 0
  for _, own in ipairs(owns) do sum = sum + own end
  return whole(ns.K.K9.floorHours * sum)
end

-- sec seconds of production. list = { { r = resident, id, units, own }, ... }, ascending: the fish on display, with own and
-- units from Production.rates. Returns the motes shed, { { from = id, value }, ... }; fly() gives them their ids.
-- A mote that the floor has no room for stays with its fish, which makes no more until there is room. Nothing is lost (K9):
-- what the fish made above that mote, in the second that finished it, stays with it too.
function Motes.shed(chamber, list, sec, cap)
  local motes = {}
  for _ = 1, sec do
    for _, one in ipairs(list) do
      local value = Motes.value(one.own)
      local acc, price = one.r.acc + one.units, value * GLIMMER
      if one.units > 0 and acc >= price and chamber.floor + value <= cap then
        one.r.acc, chamber.floor = acc - price, chamber.floor + value
        motes[#motes + 1] = { from = one.id, value = value }
      elseif one.r.acc < price then
        one.r.acc = acc
      end
    end
  end
  return motes
end

-- sec seconds pass in the water: what has settled leaves flight, and the motes just shed begin theirs. Writes its id into
-- each of motes, which then are what LIVING_MOTES tells. flight.lastId keeps an id from ever coming back.
function Motes.fly(flight, motes, sec)
  local n = 0
  for i = 1, #flight do
    local mote = flight[i]
    flight[i], mote.left = nil, mote.left - sec
    if mote.left > 0 then
      n = n + 1
      flight[n] = mote
    end
  end
  for _, mote in ipairs(motes) do
    flight.lastId = (flight.lastId or 0) + 1
    mote.id = flight.lastId
    flight[#flight + 1] = { id = mote.id, from = mote.from, value = mote.value, left = Motes.TUNABLE.flightSec }
  end
end

-- Nobody can see the water any more: whatever is in flight has settled, and what is on the floor can all be taken. Returns whether
-- anything was in flight.
function Motes.settle(flight)
  local any = #flight > 0
  for i = #flight, 1, -1 do flight[i] = nil end
  return any
end

-- K37 pays whole Glimmer and keeps the remaining twentieths for the next click. Quick Hands changes the factor by
-- one twentieth per rank (keepers-path.md:203). A mote that has settled or was clicked before pays nothing.
function Motes.click(chamber, flight, id)
  for i, mote in ipairs(flight) do
    if mote.id == id then
      local parts = mote.value * math.floor(ns.K.K37.mult * 20 + 0.5) + chamber.part
      table.remove(flight, i)
      chamber.floor, chamber.part = chamber.floor - mote.value, parts % 20
      return math.floor(parts / 20)
    end
  end
end

-- The Glimmer on the floor that has settled: all but what is in flight.
function Motes.landed(chamber, flight)
  local landed = chamber.floor
  for _, mote in ipairs(flight) do landed = landed - mote.value end
  return landed
end

-- Takes all that has settled, at its plain worth. Returns the Glimmer paid. What is in flight can still be clicked.
function Motes.sweep(chamber, flight)
  local paid = Motes.landed(chamber, flight)
  chamber.floor = chamber.floor - paid
  return paid
end
