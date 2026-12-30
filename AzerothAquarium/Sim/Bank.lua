-- The Wayfarer bank: XP from the rest of Azeroth waits here and pays out only beside catches. Pure.
-- Implements docs/design/brief.md#decided-level-progression-2026-12-01: "in-game actions both directly related to and
-- adjacent to fishing". The rules are docs/design/keepers-path.md:125-151 (kp below), the numbers K104 and K105 in ns.KP.
-- state is any table with newState's fields: rung 2 puts them into the saved `keeper` (docs/design/gdd.md:741-742). XP is
-- in whole numbers. Each deposit returns the XP it banked, 0 for none.
-- Without a saved week or a clock reading, surviving usage counts against the first known week.
-- A lost encounter list can preserve its spent count but cannot identify individual bosses.
local _, ns = ...

local Bank = {}
ns.Bank = Bank

-- TUNABLE [T]: what no document gives.
local TUNE = {
  lastLevelNeed = 0, -- the XP to the next level at level 50, which has none. The cap is then K104's capMin
}

local function newWeek(week) return { week = week, quests = 0, kills = 0, encounters = {} } end

function Bank.newState()
  return { bank = 0, bankWeek = newWeek(0), once = { zones = {}, standings = {} } }
end

-- need is the XP to the next level (ns.KP.need), nil at the last one.
function Bank.cap(need)
  local K104 = ns.KP.K104
  return math.max(K104.capMin, math.floor(K104.capLevels * (need or TUNE.lastLevelNeed) + 0.5))
end

-- XP that can be earned once only: adjacent Feats, and every Feat's credit from before install. Like zones and standings,
-- it banks past the cap (kp:144).
function Bank.credit(state, xp)
  state.bank = state.bank + xp
  return xp
end

-- A catch takes its share out: as much as it earns itself, while there is any (kp:317). catchXP is its catch, grade and
-- restock XP alone, never a Lunker's 100, a new species or a star. Returns the XP to add to the Keeper beside it.
function Bank.draw(state, catchXP)
  local paid = math.min(state.bank, catchXP)
  state.bank = state.bank - paid
  return paid
end

-- The allowances of a server week, new when a later week begins. An earlier one, from a clock set back, changes nothing.
-- A lost or unknown week (0) counts against the first known week, as in Pantry.dish.
local function weekOf(state, week)
  local used = state.bankWeek
  if week > used.week then
    if used.week == 0 then used.week = week else state.bankWeek = newWeek(week) end
  end
  return state.bankWeek
end

-- A row with an allowance. It banks whole while the bank is under the cap, so the bank can end past the cap by less than
-- one deposit (our reading of kp:144). At the cap or past it, it banks nothing and spends no allowance.
local function weekly(state, need, used, counter, perWeek, xp)
  if state.bank >= Bank.cap(need) or used[counter] >= perWeek then return 0 end
  used[counter] = used[counter] + 1
  return Bank.credit(state, xp)
end

-- week is the number of the server week. need is as for cap, at this moment.
function Bank.quest(state, week, need)
  local row = ns.KP.K105.quest
  return weekly(state, need, weekOf(state, week), "quests", row.perWeek, row.xp)
end

-- final: the last encounter of its dungeon. A kill that banked nothing is not remembered, so it can still pay that week.
function Bank.kill(state, week, need, encounterKey, final)
  local row, w = ns.KP.K105.dungeonBoss, weekOf(state, week)
  if w.encounters[encounterKey] then return 0 end
  local banked = weekly(state, need, w, "kills", row.perWeek, final and row.finalXP or row.xp)
  if banked > 0 then w.encounters[encounterKey] = true end
  return banked
end

-- The account's first visit to a map.
function Bank.zone(state, uiMapID)
  if state.once.zones[uiMapID] then return 0 end
  state.once.zones[uiMapID] = true
  return Bank.credit(state, ns.KP.K105.zone.xp)
end

local LADDER = { "Friendly", "Honored", "Revered", "Exalted" } -- kp:139, lowest first

-- name is one of LADDER's; any other is below Friendly and changes nothing. held: the character stood there when the addon
-- first saw it. The save keeps the highest standing of any character, and what lies below it has paid or never will.
function Bank.standing(state, factionID, name, held)
  local standings, before, now = state.once.standings, 0, 0
  for i, each in ipairs(LADDER) do
    if each == standings[factionID] then before = i end
    if each == name then now = i end
  end
  if now <= before then return 0 end
  standings[factionID] = name
  if held then return 0 end
  local xp = 0
  for i = before + 1, now do xp = xp + ns.KP.K105.standing[LADDER[i]] end
  return Bank.credit(state, xp)
end

-- A number a save may hold (living-barrel.md section 1).
local function sound(v) return type(v) == "number" and v >= 0 and v < 2 ^ 53 and v == math.floor(v) end

-- Mends the bank in place. Only a lost balance goes to zero. Once-only credit can put a sound one past any cap.
function Bank.repair(state, week)
  local notes, fresh = {}, Bank.newState()
  local function mend(t, field, path, value)
    t[field] = value
    notes[#notes + 1] = path .. field .. " was damaged: now " .. (type(value) == "table" and "a new one" or value)
  end
  -- A mark on a real ID is evidence of prior credit, even when its value is lost. As in Events.repair,
  -- keep at least the first standing. Report each affected table once, independent of key order.
  local function marks(t, field, path)
    if type(t[field]) ~= "table" then return mend(t, field, path, {}) end
    local list, changed = t[field], false
    for id, value in pairs(list) do
      if not sound(id) or id == 0 then
        list[id], changed = nil, true
      elseif field == "standings" then
        if not ns.KP.K105.standing[value] then list[id], changed = LADDER[1], true end
      elseif value ~= true then
        list[id], changed = true, true
      end
    end
    if changed then notes[#notes + 1] = path .. field .. " had damaged marks: repaired" end
  end

  if not sound(state.bank) then mend(state, "bank", "keeper.", 0) end
  if type(state.bankWeek) ~= "table" then mend(state, "bankWeek", "keeper.", fresh.bankWeek) end
  local used = state.bankWeek
  local known = sound(week) and week or 0
  if not sound(used.week) then mend(used, "week", "keeper.bankWeek.", known) end
  if not sound(used.quests) then mend(used, "quests", "keeper.bankWeek.", 0) end
  marks(used, "encounters", "keeper.bankWeek.")
  -- Only a paid kill leaves a mark. Lost marks cannot lower a surviving count, or vice versa.
  local paid = 0
  for _ in pairs(used.encounters) do paid = paid + 1 end
  if not sound(used.kills) or used.kills < paid then mend(used, "kills", "keeper.bankWeek.", paid) end
  -- A deposit can precede the first clock reading. Date that usage before the next weekly reset.
  if used.week == 0 and (used.quests > 0 or used.kills > 0) then used.week = known end
  if type(state.once) ~= "table" then mend(state, "once", "keeper.", fresh.once) end
  marks(state.once, "zones", "keeper.once.")
  marks(state.once, "standings", "keeper.once.")
  return notes
end
