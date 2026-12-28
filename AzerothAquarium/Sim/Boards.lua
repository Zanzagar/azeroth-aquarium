-- Boards: the weekly boards. A podium of real-item facts, and a records board of rolled weights that says so.
-- Implements docs/design/owner-forks.md#decided-round2-confirmed-2026-12-07 (fork 9 D; rules: gdd.md:578, 589, 607, 609).
-- Evidence: stub-verified only (tests/test_boards.lua).
-- Pure: the server week comes in as a number that grows by one a week. Nothing here pays anything for a place.
--   newState(week) -> our own week, the saved part: { week, species = { [item] = true }, fish, trophies, coins, top }
--   add(state, catch, week): one confirmed catch, one call a unit. catch = { item, kind, w, grade }: kind from
--       Sim/Classify, w in hundredths of a pound, grade 1 to 7. For a fish item is its species, as R1's result gives it,
--       so that a Bloated fish counts as its parent (gdd.md:271). A trophy item needs neither w nor grade. A new week
--       clears the state first; a catch of an earlier week is ignored.
--   row(state, week) -> { week, species, fish, trophies, coins, top = { { item, w, grade, flag }, ... } }: what the
--       "board" message carries. flag: "real" or "rolled". Give it the present week: the state holds the last one we
--       caught anything in, and for any other the row is empty. Without a week it is the state's own.
--   podium(rows, column, week) -> { { who, value, place }, ..., honour = true }, best first; nil, "column" for a column
--       that is no real-item fact. Columns: "species", "fish", "trophies", "coins", each a ranking of its own [T].
--       rows: a list of rows as row() gives them, ours too, each with who = "First-Last" added; one a player.
--   records(rows, week, limit) -> { { who, item, w, flag = "rolled" }, ..., honour = true }, heaviest first; all of them
--       without a limit
--   scope(route, partyDerbyOpen) -> "guild" | "party", or nil: the board a message on that route is for
-- honour: a changed client can invent catches, so every board says "honour system" (gdd.md:609).
-- The words returned are keys; the text on screen comes from Locales.
local _, ns = ...

local Boards = {}
ns.Boards = Boards

local type, pairs, insert, sort, floor, huge = type, pairs, table.insert, table.sort, math.floor, math.huge

-- Whether a value can be ranked: a whole number above 0. None earns no place [T].
local function ranks(v) return type(v) == "number" and v > 0 and v == floor(v) and v < huge end

local LUNKER = 7 -- R1's grades: 1 Runt to 6 Colossal, 7 Lunker

-- Whether a catch, or a row of `top`, has what our dice give: a weight and a grade.
local function hasRoll(c) return ranks(c.w) and ranks(c.grade) and c.grade <= LUNKER end

------------------------------------------------------------------------------------------------
-- Our own week.

-- The real-item fact each kind of catch counts for (Sim/Classify.lua:10). Other kinds count for none.
local COLUMN = { fish = "fish", trophy = "trophies", coin = "coins" }

function Boards.newState(week) return { week = week, species = {}, fish = 0, trophies = 0, coins = 0, top = {} } end

-- How a fish or a trophy item stands among the week's best; nil for a fish without a roll and for any other catch. A
-- trophy item whose name states its weight always stands by that. A tournament fish states none, but may have a roll
-- (gdd.md:274); without one its weight is 0 [T].
local function entryOf(catch)
  local trophy = catch.kind == "trophy"
  if not trophy and catch.kind ~= "fish" then return nil end
  local stated = ns.SocialModel.statedWeight(catch.item) or 0
  if stated == 0 and hasRoll(catch) then
    return { item = catch.item, w = catch.w, grade = catch.grade, flag = "rolled" }
  end
  return trophy and { item = catch.item, w = stated, grade = 0, flag = "real" } or nil
end

-- Behind every catch at least as heavy, so of equals the earlier stays ahead.
local function place(top, entry)
  local at = 1
  while top[at] and top[at].w >= entry.w do at = at + 1 end
  insert(top, at, entry)
  top[ns.K.K67.board.top + 1] = nil
end

function Boards.add(state, catch, week)
  if week < state.week then return end
  if week > state.week then
    for field, value in pairs(Boards.newState(week)) do state[field] = value end
  end
  local column = COLUMN[catch.kind]
  if not column then return end
  state[column] = state[column] + 1
  if catch.kind == "fish" then state.species[catch.item] = true end
  local entry = entryOf(catch)
  if entry then place(state.top, entry) end
end

function Boards.row(state, week)
  if week and week ~= state.week then state = Boards.newState(week) end
  local species = 0
  for _ in pairs(state.species) do species = species + 1 end
  return { week = state.week, species = species, fish = state.fish, trophies = state.trophies, coins = state.coins,
    top = ns.Util.deepCopy(state.top) }
end

------------------------------------------------------------------------------------------------
-- Everybody's. Rows were checked when they arrived (Sim/SocialModel), but a save can be damaged since: what cannot be
-- ranked is left out.

-- Calls each(who, row) for the rows of this week.
local function eachOf(rows, week, each)
  for i = 1, #rows do
    local row = rows[i]
    local who = type(row) == "table" and row.week == week and ns.SocialModel.key(row.who)
    if who then each(who, row) end
  end
end

-- The board as the reader gets it: highest first, equals by name and then as they came.
local function board(list, field)
  local came = {}
  for i = 1, #list do came[list[i]] = i end
  sort(list, function(a, b)
    if a[field] ~= b[field] then return a[field] > b[field] end
    if a.who ~= b.who then return ns.SocialModel.before(a.who, b.who) end
    return came[a] < came[b]
  end)
  list.honour = true
  return list
end

function Boards.podium(rows, column, week)
  if ns.SocialModel.badge(column) ~= "real" then return nil, "column" end
  local list = {}
  eachOf(rows, week, function(who, row)
    if ranks(row[column]) then list[#list + 1] = { who = who, value = row[column] } end
  end)
  board(list, "value")
  -- Equal values share a place and the next one is skipped [T].
  for i = 1, #list do
    local above = list[i - 1]
    list[i].place = above and above.value == list[i].value and above.place or i
  end
  return list
end

function Boards.records(rows, week, limit)
  local list = {}
  eachOf(rows, week, function(who, row)
    local top = type(row.top) == "table" and row.top or {}
    for i = 1, #top do
      local e = top[i]
      if type(e) == "table" and e.flag == "rolled" and hasRoll(e) then
        list[#list + 1] = { who = who, item = e.item, w = e.w, flag = "rolled" }
      end
    end
  end)
  board(list, "w")
  for i = #list, (limit or #list) + 1, -1 do list[i] = nil end
  return list
end

-- The guild has a board, and a party for as long as its derby is open (fork 9 D). A party grown into a raid is still that
-- party: its messages go to RAID (Adapters/Comm.lua). There is no realm-wide board.
function Boards.scope(route, partyDerbyOpen)
  if route == "GUILD" then return "guild" end
  return partyDerbyOpen and (route == "PARTY" or route == "RAID") and "party" or nil
end
