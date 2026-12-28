-- The home cities: the factions whose standing brings decor. Implements
-- docs/design/owner-forks.md#decided-beyond-fishing-2026-12-01: "real quests, dungeon clears and reputations unlock rare decor,
-- visitors and themes". The rule is K65 (docs/design/gdd.md:244, :561): Honored with a home city gives its decor set, Exalted a
-- chamber trim. Pure data; the TOC may load it anywhere in Data.
--   ns.Factions[factionID] = { city, decor, trim, held, src }. nil for a faction that is no home city
--       city   a text of ours, which never changes: the id its decor set will have in ns.DecorData. It is no name for the screen
--       decor  its decor set: { held, src }. trim: the chamber trim, { held, src }. held = true: no ID for it is known yet
--       held   true for a faction that may turn out to be a home city. It has nothing else but src, and brings nothing until then
--       src    its line in the client's table
-- A line of the client's table is one of its CSV export, the header being line 1:
--   Faction https://wago.tools/db2/Faction/csv?build=1.60.1.71139 (sha256 8d83f21f58cd2835a49085d58fab481305220d1d26c5e99d148583a48a137d6c)
local _, ns = ...

local GDD = "docs/design/gdd.md:"
local function client(line) return "https://wago.tools/db2/Faction/csv?build=1.60.1.71139, line " .. line end

local function home(city, line)
  return { city = city, decor = { held = true, src = GDD .. 561 }, trim = { held = true, src = GDD .. 508 }, src = client(line) }
end

-- [T] No document lists the home cities. These are the eight home factions of Classic; two of them are a people without a city of
-- its own.
ns.Factions = {
  [47] = home("ironforge", 44),
  [54] = home("gnomeregan", 51), -- the Gnomeregan Exiles
  [68] = home("undercity", 65),
  [69] = home("darnassus", 66),
  [72] = home("stormwind", 69),
  [76] = home("orgrimmar", 73),
  [81] = home("thunderBluff", 78),
  [530] = home("darkspear", 126), -- the Darkspear Trolls
  [2778] = { held = true, src = client(233) }, -- the Windshapers of the Skyborne
  [2779] = { held = true, src = client(234) }, -- the High Order of the Skyborne
}
