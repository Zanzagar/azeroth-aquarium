-- What a fish looks like: one table of plain values, for a 3D body and an icon alike. One meaning a channel, so that a grey
-- fish always means its mood (docs/design/gdd.md:675-686).
-- Implements docs/design/owner-forks.md#decided-look-fallback-2026-12-01. Stub-verified only (tests/test_look.lua).
-- Pure: nothing here draws, and which body the client can load is not known here.
--   Look.of(fish, ctx) -> { display, icon, scale, alpha, desaturation, speed, shine, glint, quality }, a new table
--       fish: a row of R1's view (docs/design/living-barrel.md section 3). It reads item, grade, q, sheen, temperament,
--           mark, carrier, and two fields that R1 has not: legend = true (K40), and parent = the parent's item ID for a
--           caller whose item is the Bloated fish itself. R1's own item is the parent already.
--       ctx: { mood = "content", "making", "peckish" or "sulking", isNight = boolean }. Without a mood here the row's own
--           counts. With neither the fish keeps its colours.
--       display: a creature display ID, or nil when icon is true. An unknown fish is an icon too.
--       scale: the species' base times the grade    alpha: 1, less for a Ghost or an Opaline
--       desaturation: 0 to 1, the mood              speed: of the animation, 1 unless Flighty or Placid
--       shine: "Mark" (a matched pair), "Gleam", "Opaline" or nil. A matched pair comes before its fish's sheen [T].
--       glint: true at night for a fish that carries a mark without being a matched pair
--       quality: q, for the badge
--   Look.body(fish) -> its row of ns.Bodies, or { icon = true }
local _, ns = ...

local Look = {}
ns.Look = Look

-- TUNABLE: numbers that no document gives. Provisional defaults.
local TUNE = {
  -- K68 gives Runt 0.85 and Colossal 1.35 and leaves out the four grades between them. These lie between those two, with
  -- Sound at the species' own size.
  gradeScale = { Slight = 0.95, Sound = 1.0, Hefty = 1.1, Prize = 1.2 },
}

local LUNKER = 7 -- R1's grades: 1 Runt to 6 Colossal, 7 Lunker

-- R1's moods as K50 names them. A fish that is making up has its colour back (gdd.md:320).
local MOOD = { content = "Content", making = "Content", peckish = "Peckish", sulking = "Sulking" }

local function sizeOf(fish)
  local K = ns.K
  if fish.legend then return K.K40.scale end
  if fish.grade == LUNKER then return K.K68.lunkerScale end
  local name = K.K13.grades[fish.grade]
  return name and (K.K68.gradeScale[name] or TUNE.gradeScale[name]) or 1
end

local SHINES = { Gleam = "Gleam", Opaline = "Opaline" } -- a Ghost is only translucent (gdd.md:682-683)

local function shineOf(fish)
  if fish.mark and not fish.carrier then return "Mark" end
  return SHINES[fish.sheen]
end

local ICON = { icon = true }

function Look.body(fish)
  return ns.Bodies[fish.parent or fish.item] or ICON
end

function Look.of(fish, ctx)
  local body = Look.body(fish)
  return { display = body.display, icon = body.icon == true, scale = (body.scale or 1) * sizeOf(fish),
    alpha = ns.K.K68.alpha[fish.sheen] or 1, desaturation = ns.K.K50[MOOD[ctx.mood or fish.mood]] or 0,
    speed = ns.K.K68.animSpeed[fish.temperament] or 1,
    shine = shineOf(fish), glint = fish.carrier == true and ctx.isNight == true, quality = fish.q }
end
