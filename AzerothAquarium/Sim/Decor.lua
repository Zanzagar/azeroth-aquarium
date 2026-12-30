-- Decor: which pieces stand in a chamber, what of its Comfort budget they use, and what a used budget and a complete set give.
-- Pure. Implements docs/design/owner-forks.md#decided-beyond-fishing-2026-12-01: "visiting zones unlocks themed tank biomes and
-- decor". The rules are K36 (docs/design/gdd.md:215) and docs/design/gdd.md:514-523; the pieces and the sets are ns.DecorData.
--
-- state is the saved `aquarium`. state.decor = Decor.newState() holds what the player owns, { [id] = how many }, those that stand
-- somewhere included: whoever gives him a piece adds one there, and nothing here takes one away. A chamber's own `decor` holds
-- what stands in it, { { id, x, y, layer }, ... }, and is not there before the first piece. x, y and layer are whole numbers from 0,
-- as any in the save (living-barrel.md section 1); what they measure is the Arrange screen's to say.
-- talents = what ns.Talents.effects gives, not the ranks; nil for none. valet = whether the makrura valet has a companion slot (K59).
-- placed = a chamber's `decor`, or nil. Nothing here moves a piece because a budget fell: only the player takes one back.
-- A tier that is bought raises the budget too, so a chamber at 80 % can fall below that and lose its mood floor until more stands there:
-- whoever offers the tier says so. The caller answers for ns.readOnly.
--   Decor.newState()                  -> what a new account owns: nothing
--   Decor.budget(tier, talents, valet) -> the points of a chamber. tier: its saved level, 0 for the deed alone
--   Decor.used(placed)                -> the points used, and how many pieces stand there: each is an actor of K34's one 3D budget,
--       display decor too, which uses no points
--   Decor.mayPlace(state, chamber, id, ctx) -> true, or nil and the first that holds: "unknown" (no such piece), "closed" (the
--       chamber, or it is a later rung's), "none" (no copy that does not stand somewhere) or "budget" (it would be passed).
--       ctx = { talents, valet }
--   Decor.place(state, chamber, { id, x, y, layer }, ctx) -> its place in the list, the last; or nil and mayPlace's reason or
--       "position" (one that the save cannot hold), and then nothing has changed
--   Decor.take(state, chamber, index) -> the id of the piece taken back, which can stand elsewhere now; or nil and "gone"
--   Decor.sets(placed)                -> the ids of the complete sets, in the order of ns.DecorData.sets
--   Decor.effects(placed, ctx)        -> { moodFloor = what is added to the least mood, 0.1 or 0, production = what the chamber's
--       complete sets add, 0.05 for 5 % }. ns.Production decides what becomes of both. ctx = { tier, talents, valet }
--   Decor.unique(owned)               -> how many different pieces count for the feats (docs/design/feats.md:166). owned: state.decor
--   Decor.repair(state)               -> notes. It comes after ns.Aquarium.repair and ns.Chamber.repair
local _, ns = ...

local Decor = {}
ns.Decor = Decor

function Decor.newState() return {} end

-- A number a save may hold (living-barrel.md section 1).
local function sound(v) return type(v) == "number" and v >= 0 and v < 2 ^ 53 and v == math.floor(v) end

-- What the valet gives, or an empty row without him.
local function valetGives(valet)
  for _, companion in ipairs(ns.K.K59.companions) do
    if valet and companion.name == "Makrura valet" then return companion end
  end
  return {}
end

-- TUNABLE [T]: K36 has no budget for a deed without a tier. It is the first tier's, and Comfort Craft, which gives a point for
-- each tier (docs/design/keepers-path.md:205), adds nothing to it.
function Decor.budget(tier, talents, valet)
  local points = ns.K.K36.pointsByLevel[math.max(tier, 1)]
  return points + tier * (talents and talents.comfortPerLevel or 0) + (valetGives(valet).comfort or 0)
end

-- What a piece takes of the budget. One that ns.DecorData does not have, saved by a later rung, takes nothing here.
local function costOf(id)
  local piece, K36 = ns.DecorData.byID[id], ns.K.K36
  if not piece then return 0 end
  return piece.display and K36.displayDecorComfort or K36.pieceCost[piece.size]
end

local function isID(id) return type(id) == "string" or sound(id) end

-- Whether a saved list holds a piece at this place. Any other key, and anything else there, is damage.
local function isPiece(place, v) return sound(place) and place >= 1 and type(v) == "table" and isID(v.id) end

function Decor.used(placed)
  local points, count = 0, 0
  for place, each in pairs(placed or {}) do
    if isPiece(place, each) then points, count = points + costOf(each.id), count + 1 end
  end
  return points, count
end

-- A chamber that is open, or nil. One of a later rung is none here: nobody knows its budget.
local function openChamber(state, id) return ns.Chambers.byID[id] and state.chambers[id] end

-- How many of each piece stand in any chamber: { [id] = count }. No repair sees to a later rung's, so its list may have gaps.
local function standing(state)
  local count = {}
  for _, chamber in pairs(state.chambers) do
    local decor = type(chamber) == "table" and chamber.decor
    for place, each in pairs(type(decor) == "table" and decor or {}) do
      if isPiece(place, each) then count[each.id] = (count[each.id] or 0) + 1 end
    end
  end
  return count
end

function Decor.mayPlace(state, chamber, id, ctx)
  local home = openChamber(state, chamber)
  if not ns.DecorData.byID[id] then return nil, "unknown" end
  if not home then return nil, "closed" end
  if (standing(state)[id] or 0) >= (state.decor[id] or 0) then return nil, "none" end
  local cost = costOf(id)
  -- A piece that costs nothing fits in any budget, even in one that fell below what stands there.
  if cost > 0 and Decor.used(home.decor) + cost > Decor.budget(home.level, ctx.talents, ctx.valet) then return nil, "budget" end
  return true
end

function Decor.place(state, chamber, piece, ctx)
  local ok, why = Decor.mayPlace(state, chamber, piece.id, ctx)
  if not ok then return nil, why end
  if not (sound(piece.x) and sound(piece.y) and sound(piece.layer)) then return nil, "position" end
  local home = state.chambers[chamber]
  home.decor = home.decor or {}
  home.decor[#home.decor + 1] = { id = piece.id, x = piece.x, y = piece.y, layer = piece.layer }
  return #home.decor
end

function Decor.take(state, chamber, index)
  local home = openChamber(state, chamber)
  local piece = home and home.decor and home.decor[index]
  if not piece then return nil, "gone" end
  table.remove(home.decor, index)
  return piece.id
end

function Decor.sets(placed)
  local stands, complete = {}, {}
  for place, each in pairs(placed or {}) do
    if isPiece(place, each) then stands[each.id] = true end
  end
  for _, set in ipairs(ns.DecorData.sets) do
    local isWhole = true
    for _, piece in ipairs(set.pieces) do isWhole = isWhole and stands[piece.id] == true end -- a held one has no id
    if isWhole then complete[#complete + 1] = set.id end
  end
  return complete
end

-- Our reading of K36: each complete set gives its 5 %, not all of them together.
function Decor.effects(placed, ctx)
  local K36, talents, sets = ns.K.K36, ctx.talents or {}, #Decor.sets(placed)
  local share = Decor.used(placed) / Decor.budget(ctx.tier, talents, ctx.valet)
  local each = K36.setBonus + (talents.setBonus or 0) + (valetGives(ctx.valet).setBonus or 0)
  local master = math.min(ns.TalentsData.caps.productionPerSet, sets * (talents.productionPerSet or 0))
  return { moodFloor = share >= K36.usedShare and K36.moodFloor or 0, production = sets * each + master }
end

function Decor.unique(owned)
  local n = 0
  for id, count in pairs(owned) do
    local piece = ns.DecorData.byID[id]
    if piece and count > 0 and not ns.DecorData.unscored[piece.source] then n = n + 1 end
  end
  return n
end

-- Mends the pieces of one chamber. path: the list's name for the notes.
local function mendPlaced(chamber, path, note)
  if type(chamber.decor) ~= "table" then
    chamber.decor = nil
    return note(path, " was damaged: dropped")
  end
  local places, list, dropped, hasGaps = {}, {}, 0, false
  for place, each in pairs(chamber.decor) do
    if isPiece(place, each) then places[#places + 1] = place else dropped = dropped + 1 end
  end
  table.sort(places)
  for i, place in ipairs(places) do
    list[i], hasGaps = chamber.decor[place], hasGaps or place ~= i
    for _, field in ipairs({ "x", "y", "layer" }) do
      if not sound(list[i][field]) then
        list[i][field] = 0
        note(path, ".", i, ".", field, " was damaged: now 0")
      end
    end
  end
  chamber.decor = list
  if dropped > 0 then note(path, ": damaged pieces dropped: ", dropped) elseif hasGaps then note(path, " had gaps: now closed") end
end

-- Mends the decor of a save where it stands. Returns a list of notes, empty when nothing was wrong. A piece that stands is the
-- player's, so he owns at least as many as stand; that gives him nothing he does not have. A lost number becomes just that.
-- Pieces past the budget stay, and so does what a later rung saved: its pieces, its fields and its chambers.
function Decor.repair(state)
  local notes = {}
  local function note(...) notes[#notes + 1] = table.concat({ "aquarium.", ... }) end

  for _, row in ipairs(ns.Chambers.rows) do
    local chamber = state.chambers[row.id]
    if type(chamber) == "table" and chamber.decor ~= nil then mendPlaced(chamber, "chambers." .. row.id .. ".decor", note) end
  end

  local stands = standing(state) -- after that: what was dropped gives no copy
  if type(state.decor) ~= "table" then
    state.decor = stands
    note("decor was damaged: now what stands")
  end
  local wrong = {}
  for id, count in pairs(state.decor) do
    if not isID(id) or not sound(count) or count < (stands[id] or 0) then wrong[#wrong + 1] = id end
  end
  for id in pairs(stands) do
    if state.decor[id] == nil then wrong[#wrong + 1] = id end
  end
  table.sort(wrong, function(a, b) -- by what the notes say, and of two that print alike the number first
    local x, y = tostring(a), tostring(b)
    if x ~= y then return x < y end
    return type(a) < type(b)
  end)
  for _, id in ipairs(wrong) do
    state.decor[id] = isID(id) and (stands[id] or 0) or nil
    note("decor.", tostring(id), " was damaged: ", isID(id) and "now " .. state.decor[id] or "dropped")
  end
  return notes
end
