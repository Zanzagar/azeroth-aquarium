-- The trip summary's text: one running summary of a fishing trip instead of a message per catch.
-- Implements docs/design/brief.md#decided-lean-progression-2026-12-01 ("one trip summary"). The rules are docs/design/gdd.md:227
-- (K48), :259 and :279, and docs/design/keepers-path.md:286-291 (K112). It reads catch results and the Keeper's view
-- (docs/design/living-barrel.md sections 2 and 3). Pure: it draws, prints and saves nothing.
--   Trip.new()          -> trip
--   trip:Add(result)    one unit that was caught
--   trip:Lost(reason, isFishing)   one unit without a receipt, with ns.Catch's reason. It pays nothing. isFishing: the player
--                       fishes now (K46). If not, it was told late: it joins the trip that is over, or stands alone before any.
--   trip:Stop(keeper)   fishing lapsed (K46). The trip stays, and what is caught next, or lost while fishing, begins a new one.
--   trip:Active()       -> whether a trip is going on
--   trip:Rows()         -> { { item, name, kind, q, count, note }, ... }, copies, the group that began last first
--       item is the one that came out of the water, a Bloated fish's own, so that its icon is right.
--       kind is the result's, or "lost" (no item, no name), or "more" (the last row: name = "and 3 more", count = the
--       catches in those three groups). name is nil when no result gave one, note when a find has no news, and q but for fish.
--   trip:Footer(keeper) -> { glimmer, xp, line }: the trip's totals. keeper as it is now, or nil after a stop for the one then.
local _, ns = ...

local Trip = {}
ns.Trip = Trip
Trip.__index = Trip

-- TUNABLE: a number that no document gives. Provisional default.
Trip.TUNABLE = {
  provisional = true,
  maxGroups = 50, -- rows before "and n more": far more than one water gives, and few enough to scroll through
}

local RARE = 3 -- its place in K14's tiers

local function reset(trip)
  trip.active = false
  trip.glimmer, trip.xp = 0, 0
  trip.from, trip.to = nil, nil -- the first and the last level that its catches made
  trip.groups, trip.byKey = {}, {}
  return trip
end

function Trip.new() return reset(setmetatable({}, Trip)) end

-- A lost catch begins a trip too, while the player fishes. In the stopped one, the next catch would sweep its row away unseen.
local function begin(trip)
  if not trip.active then reset(trip).active = true end
end

local PLAIN = { display = "Joined the tank", reserve = "To the Reserve", restock = "Restocked" } -- a find has no such news
local LEAST = 6 -- the weight of the notes that a whole group shares

-- The best that can be said of a catch, and its place among the news: 1 is best. A Lunker comes before its tier: it is Epic
-- at least (K14), so behind it nobody would ever read "Lunker".
local function newsOf(result)
  if result.reason == "full" then return LEAST, "No room: restocked" end -- it is gone, whatever else it was
  local firsts = result.firsts
  if firsts.species then return 1, "New species" end
  if result.firstLive then return 1, "First for the Living Barrel" end -- one of its kind was recorded before (gdd.md:249)
  if firsts.grade and result.action == "restock" then return 2, "First " .. ns.Resident.GRADES[result.grade] .. ": restocked" end
  if firsts.grade then return 2, "Kept: first " .. ns.Resident.GRADES[result.grade] end
  if firsts.sheen then return 3, "Kept: first " .. result.sheen end
  if result.lunker then return 4, "Lunker" end
  if result.q and result.q >= RARE then return 5, ns.K.K14.tiers[result.q] end
  return LEAST, PLAIN[result.action]
end

-- What makes two catches equal: the same item, gone the same way, of the same quality. A Bloated fish is another item under
-- its parent's ID, and one that found no room has a row of its own (living-barrel.md section 6).
local function keyOf(result)
  return table.concat({ tostring(result.item), tostring(result.bloated), result.action, tostring(result.reason == "full"),
    tostring(result.q) }, ";")
end

-- Counts one unit in its group. The group keeps its best news, and the later of two alike.
local function count(trip, key, weight, row)
  local group = trip.byKey[key]
  if not group then
    group = { row = row, weight = weight, count = 0 }
    trip.byKey[key], trip.groups[#trip.groups + 1] = group, group
  end
  group.count = group.count + 1
  group.row.name = group.row.name or row.name
  if weight <= group.weight then group.weight, group.row.note = weight, row.note end
end

function Trip:Add(result)
  begin(self)
  local weight, note = newsOf(result)
  count(self, keyOf(result), weight,
    { item = result.caught, name = result.name, kind = result.kind, q = result.q, note = note })
  self.glimmer, self.xp = self.glimmer + result.glimmer, self.xp + result.xp
  for _, gained in ipairs(result.levels) do self.from, self.to = self.from or gained.level, gained.level end
end

-- The two reasons that say where the unit is. Of any other nobody knows it: it may be in the bags (Adapters/Catch.lua).
local LOST = { bagsFull = "Bags full", leftInWindow = "Not picked up" }

function Trip:Lost(reason, isFishing)
  if isFishing then begin(self) end
  local note = LOST[reason] or "No loot message seen"
  count(self, note, LEAST, { kind = "lost", note = note })
end

function Trip:Stop(keeper) self.active, self.keeper = false, keeper end

function Trip:Active() return self.active end

function Trip:Rows()
  local rows, groups = {}, self.groups
  local hidden = math.max(0, #groups - Trip.TUNABLE.maxGroups)
  for i = #groups, hidden + 1, -1 do
    local row = ns.Util.shallowCopy(groups[i].row)
    row.count = groups[i].count
    rows[#rows + 1] = row
  end
  if hidden > 0 then
    local catches = 0
    for i = 1, hidden do catches = catches + groups[i].count end
    rows[#rows + 1] = { kind = "more", name = "and " .. hidden .. " more", count = catches }
  end
  return rows
end

function Trip:Footer(keeper)
  keeper = keeper or self.keeper
  local line, from, to, after = "Keeper +" .. self.xp .. " XP", self.from, self.to, keeper.next
  if to then line = line .. (from < to and ", levels " .. from .. "-" or ", level ") .. to end
  if after and self.active then
    line = line .. " · " .. keeper.xp .. " / " .. keeper.need .. " to level " .. after.level
  elseif after then
    line = line .. " · next: level " .. after.level .. " brings " .. after.reward
  elseif to ~= keeper.level then -- the last level, unless the trip's own levels end on it
    line = line .. " · level " .. keeper.level
  end
  return { glimmer = self.glimmer, xp = self.xp, line = line }
end
