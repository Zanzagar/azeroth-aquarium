-- The quests that bring something into the tank. Implements docs/design/owner-forks.md#decided-beyond-fishing-2026-12-01: "real
-- quests, dungeon clears and reputations unlock rare decor, visitors and themes". What each brings is docs/design/gdd.md:557 and
-- :559. Pure data; the TOC may load it anywhere in Data.
--   ns.Quests[questID] = { kind, relic or plaques or feat, held, src }. nil for a quest that brings nothing of its own
--       kind     "relic", "plaque" or "feat": which of the three fields it has
--       relic    { set, pieces }. set: a text of ours, which never changes: the id its set will have in ns.DecorData.
--                pieces: a list of { id = the fileID of its model, held, src }, as in ns.Encounters
--       plaques  the keys for ns.Collections.plaque, one for each plaque
--       feat     the code of a Feat of Strength (docs/design/feats.md:393)
--       held     true while nothing that it brings has a sourced ID. A held piece has none
--       src      the line that names the quest
-- The quest IDs are leads: the research has them from addons and websites, not from the client's own tables.
local _, ns = ...

local FISHING, GDD = "docs/research/forever-fishing.md:", "docs/design/gdd.md:"

-- [T] No document says how many pieces the two relics have: one entry stands for them until their IDs are known.
local function heldRelic(set) return { set = set, pieces = { { held = true, src = GDD .. 559 } } } end

ns.Quests = {
  [6607] = { kind = "relic", relic = heldRelic("anglersTackle"), held = true, src = FISHING .. 59 }, -- Nat Pagle, Angler Extreme
  [99143] = { kind = "relic", relic = heldRelic("coinFountain"), held = true, src = FISHING .. 113 }, -- Bottles and Baubles
  -- Tip the Scales, one for each of three tournament fish. The research does not say which quest takes which.
  [97065] = { kind = "plaque", plaques = { "quest:97065" }, src = FISHING .. 104 },
  [97066] = { kind = "plaque", plaques = { "quest:97066" }, src = FISHING .. 104 },
  [97067] = { kind = "plaque", plaques = { "quest:97067" }, src = FISHING .. 104 },
  [8193] = { kind = "feat", feat = "FS1", src = FISHING .. 92 }, -- Master Angler: a win in the Extravaganza
}
