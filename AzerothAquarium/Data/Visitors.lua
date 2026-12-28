-- The visitors: every creature that can drop by a chamber, in one table. Implements
-- docs/design/brief.md#decided-brief-2026-12-01, points 4 and 5: WoW's own creatures, and a tank that expands. The rules are
-- K30 and K63 (docs/design/gdd.md:209, :242) and docs/design/gdd.md:541-543; Sim/Visitors.lua applies them.
-- Pure data; the TOC loads it after Data/Constants.lua.
local _, ns = ...

-- TUNABLE [T]: what no document gives. Provisional defaults.
local TUNE = {
  provisional = true,
  -- How likely a row is beside the others. The documents say "rarely" of two and "the rare weight" of a third (gdd.md:541,
  -- docs/design/feats.md:307), with no number. At these a rare one is in 1 of 22 visits before any theme counts.
  common = 4, rare = 1,
  -- The Lurker's: gdd.md:242 leaves it to tools/pacing.lua, which does not count visitors yet. As likely as a common one.
  lurker = 4,
  -- "Weighted by chamber theme, decor tags, food" (gdd.md:541): how many times as likely a row is in a chamber with one of its
  -- themes, or with a piece of that theme's set. Food does nothing yet: no document says which food draws whom.
  themeFactor = 3,
  -- Which gifts are a piece of decor, while there is one that the player does not have: K30 gives no share.
  pieceShare = 1 / 4,
  -- When the rolls come that Welcoming Waters and the tide spirit add, in minutes after a 20-minute roll. Rolling faster would not
  -- do: a visitor in the chamber blocks a roll, and every 18 minutes would bring fewer visits than every 20. At the first of the two,
  -- a rank of the talent gives its 10 %, and the spirit makes it certain. The second comes only beside the spirit, and there a rank
  -- gives that many times its 10 %.
  extraRollMin = 10, spiritRollMin = 5, besideSpirit = 2,
}

local ASSETS, POOL = "docs/research/wow-assets.md:", "docs/design/gdd.md:541"

-- One row a creature:
--   id       what the save holds, so it never changes, and no row is ever taken out. It is no text for the screen
--   display  its creature display. Each has this one role (docs/design/consolidation.md, D3)
--   tag      its source, one of ns.K.K30.sources. Later kinds are rows of this table too, water pets among them ("pet":
--            docs/design/owner-forks.md:308-309), once a probe has shown that the pet journal can be read
--   weight   how likely it is beside the others
--   themes   { [theme] = true }: where it is likelier. A zone's theme goes by its page's id in ns.Pages, a relic's by its set's
--            in ns.DecorData. [T] A row has that of the place whose creatures wear its display in the source, if it names one
--   unlock   what has to be true before it comes: rung = the one that ships it (docs/design/gdd.md section 14); relic = a relic
--            that the player has; feats = Feat points; optIn = true: only for a player who switched it on
--   held     true for one without a sourced display yet. It never comes and counts for nothing
--   src      the line of the research that names the display, or for a held row the one that asks for the creature
local rows = {
  { id = "bronzeCrab", display = 342, tag = "base", weight = TUNE.common, themes = { westfall = true },
    unlock = { rung = 6 }, src = ASSETS .. 502 },
  { id = "sapphireCrab", display = 979, tag = "base", weight = TUNE.common, themes = { darkshore = true },
    unlock = { rung = 6 }, src = ASSETS .. 503 },
  -- The next three stand in for displays that got another role: makrura 2835, siren 4973 and the croaker's two frogs. No design
  -- document gives these three a role, as docs/design/consolidation.md:2261-2263 asks; the early drafts in its folders do not count.
  -- Not frog 901, which is two pets' display (docs/research/boss-and-shore-assets.md:186).
  { id = "makrura", display = 1246, tag = "base", weight = TUNE.common, themes = { durotar = true },
    unlock = { rung = 6 }, src = ASSETS .. 521 },
  { id = "siren", display = 4980, tag = "base", weight = TUNE.common, themes = {}, unlock = { rung = 6 }, src = ASSETS .. 102 },
  { id = "frog", display = 1924, tag = "base", weight = TUNE.common, themes = {}, unlock = { rung = 6 }, src = ASSETS .. 92 },
  { id = "threshadon", display = 2836, tag = "base", weight = TUNE.rare, themes = { blackfathom = true },
    unlock = { rung = 6 }, src = ASSETS .. 513 },
  { id = "hydra", display = 10898, tag = "base", weight = TUNE.rare, themes = { ashenvale = true },
    unlock = { rung = 6 }, src = ASSETS .. 526 },
  -- [T] "Behind a relic" (gdd.md:541) does not say which. Blackfathom's is the one relic set that Data/Decor.lua has, and its
  -- statue is a naga's.
  { id = "naga", display = 4763, tag = "base", weight = TUNE.common, themes = { blackfathom = true },
    unlock = { rung = 7, relic = "blackfathom" }, src = ASSETS .. 523 },
  -- Two that the design asks for. The one sea snake is the eel's body. Of the two gilgoblins 144023 is a companion's later look, and
  -- 129946 has the same model and skin (docs/research/wow-assets.md:93), so it would look like that companion.
  { id = "seaSnake", held = true, tag = "base", weight = TUNE.common, themes = {}, unlock = { rung = 6 }, src = POOL },
  { id = "gilgoblin", held = true, tag = "base", weight = TUNE.common, themes = {}, unlock = { rung = 6 }, src = POOL },

  -- The gift of the 16th point milestone (docs/design/feats.md:307). Its display is in the client's own tables only: probe P4.
  { id = "hammerhead", display = 12198, tag = "Feats", weight = TUNE.rare, themes = {},
    unlock = { rung = 6, feats = ns.KP.K205.points[16] }, src = ASSETS .. 112 },
  { id = "lurker", display = 143835, tag = "Lurker", weight = TUNE.lurker, themes = {},
    unlock = { rung = 6, optIn = true }, src = ASSETS .. 512 },
}

ns.VisitorsData = { provisional = true, TUNE = TUNE, rows = rows, byID = {} }
for _, row in ipairs(rows) do ns.VisitorsData.byID[row.id] = row end
