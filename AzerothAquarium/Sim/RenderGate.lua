-- How much of the tank may be 3D: everything, only the showcase fish ("Focus 3D"), or nothing (icons). The owner's order.
-- Implements docs/design/owner-forks.md#decided-look-fallback-2026-12-01; the limits are K34 (docs/design/gdd.md:213) and
-- the showcase fish docs/design/gdd.md:688-694. Stub-verified only (tests/test_rendergate.lua).
-- Pure. The rows come from the bench, never from the frame rate of the moment, so nothing here steps down in play.
--   mode(rows, wanted) -> "full", "focus" or "icons", count: how many actors may be 3D (wanted, the largest count that
--       passed, or 0)
--       rows: { { actors, fpsLoss, ms }, ... } in any order. fpsLoss: the part of the bench's baseline that was lost,
--           (baseline - fps) / baseline, so 0.05 is 5 %. ms: addon time a frame.
--       wanted: every actor the tank would draw in 3D. The bench measures a few counts only (5, 15 and 30 today), so a
--           count between two of them is judged by the larger one, which costs more: what holds for 15 holds for 12 [T].
--   budget(counts, cap) -> the actors left for fish. counts: { companions, visitors, sparkles, decor, ... }, the actors that
--       are drawn in 3D, by kind. Every kind counts but fish, which may be there too. In Focus 3D only showcase fish are
--       actors (docs/design/gdd.md:691), so only what follows them, their sparkles, is left to count.
--   pick(fish, cap, ctx) -> { [id] = true, ... }: the showcase fish to draw in 3D, at most cap of them
--       fish: rows of R1's view: { id, item, q }, and what ns.Look.body reads. legend = true for a Legend.
--       ctx: { hovered = id or nil, newest = id of the newest catch or nil }
--       A fish without a body is an icon in any case, so it takes no place.
local _, ns = ...

local RenderGate = {}
ns.RenderGate = RenderGate

local ipairs, pairs, max, min, sort = ipairs, pairs, math.max, math.min, table.sort

-- A cost that was not measured is no proof, so it does not pass.
local function passes(row)
  local K34 = ns.K.K34
  return row.fpsLoss ~= nil and row.fpsLoss <= K34.maxFpsLoss and row.ms ~= nil and row.ms <= K34.maxAddonMsPerFrame
end

function RenderGate.mode(rows, wanted)
  local passed = {} -- by actor count; a count measured twice has to pass both times
  for _, row in ipairs(rows) do passed[row.actors] = passed[row.actors] ~= false and passes(row) end
  local judge, focus = nil, 0
  for actors, ok in pairs(passed) do
    if actors >= wanted then
      if not judge or actors < judge then judge = actors end
    elseif ok and actors >= ns.K.K34.focusMinActors and actors > focus then
      focus = actors
    end
  end
  if judge and passed[judge] then return "full", wanted end
  if focus > 0 then return "focus", focus end
  return "icons", 0
end

local EPIC = 4 -- R1's q: 1 Common to 5 Legendary

-- The order over the cap; within a place the better quality goes first, then the lower id [T].
local function placeOf(fish, ctx)
  if fish.id == ctx.hovered then return 1 end
  if fish.id == ctx.newest then return 2 end
  if fish.legend then return 3 end
  if fish.q >= EPIC then return 4 end
  return nil
end

function RenderGate.pick(fish, cap, ctx)
  local showcase = {}
  for _, f in ipairs(fish) do
    local place = placeOf(f, ctx)
    if place and ns.Look.body(f).display then showcase[#showcase + 1] = { id = f.id, q = f.q, place = place } end
  end
  sort(showcase, function(a, b)
    if a.place ~= b.place then return a.place < b.place end
    if a.q ~= b.q then return a.q > b.q end
    return a.id < b.id
  end)
  local in3D = {}
  for i = 1, min(cap, #showcase) do in3D[showcase[i].id] = true end
  return in3D
end

function RenderGate.budget(counts, cap)
  for kind, n in pairs(counts) do
    if kind ~= "fish" then cap = cap - n end
  end
  return max(0, cap)
end
