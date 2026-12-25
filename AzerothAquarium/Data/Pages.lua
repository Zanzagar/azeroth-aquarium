-- The Codex's pages by map, R1's starter band only. Implements docs/design/brief.md#decided-gdd-plan-2026-12-01
-- (docs/design/gdd.md:462). Pure data, no WoW API.
-- Client: WoW Forever build 1.60.1.71139. Table (wago.tools DB2 CSV export):
--   UiMap https://wago.tools/db2/UiMap/csv?build=1.60.1.71139 (sha256 1f4aac70eaac015b1d2d0ea0faf6e3d7fb2cf7afdf45e5bb6772d9b80a72346b): ID, Name_lang
-- Zones: docs/research/forever-fishing.md:158 ("ffish" here), and :165 for Zephras Isle, which has two maps (gdd.md:462).
-- Names are enUS: read them at runtime.
--   Pages.list, Pages.byID[id]
--   Pages.of(uiMapID) -> page or nil
--       page = { id, name, band = "starter", maps = { uiMapID, ... }, required = { speciesID, ... }, also = { speciesID, ... } }
--       required: the fish its stars ask for. also: other fish caught there. Every caller gets the same page, so nobody
--       may change it.
--   Pages.isHome(uiMapID, speciesID) -> whether a fish caught there is in its home water, where alone it can be a
--       Lunker. speciesID: a Bloated fish's parent (ns.Species.of), never the Bloated fish itself.
-- A page's id is saved (docs/design/living-barrel.md, codex.pages), so it never changes.
local _, ns = ...

local Pages = {}
ns.Pages = Pages

-- TUNABLE: a rule that no document gives. gdd.md:295 says "home pages only", and most maps have no page yet.
Pages.TUNABLE = {
  provisional = true,
  homeWithoutPage = true, -- or nobody outside the starter zones could catch a Lunker before R2
}

-- Fish: Raw Brilliant Smallfish 6291 (ffish:180) and Raw Slitherskin Mackerel 6303 (ffish:181). Smallfish in Durotar,
-- Teldrassil and on Zephras Isle come from Wowhead's Forever samples ("+WH-F", ffish:169).
Pages.list = {
  { id = "elwynn", name = "Elwynn Forest", band = "starter", maps = { 1429 }, required = { 6291 }, also = {} },
  { id = "dunmorogh", name = "Dun Morogh", band = "starter", maps = { 1426 }, required = { 6291 }, also = {} },
  { id = "tirisfal", name = "Tirisfal Glades", band = "starter", maps = { 1420 }, required = { 6291 }, also = {} },
  { id = "mulgore", name = "Mulgore", band = "starter", maps = { 1412 }, required = { 6291 }, also = {} },
  { id = "durotar", name = "Durotar", band = "starter", maps = { 1411 }, required = { 6303 }, also = { 6291 } },
  { id = "teldrassil", name = "Teldrassil", band = "starter", maps = { 1438 }, required = { 6303 }, also = { 6291 } },
  { id = "zephras", name = "Zephras Isle", band = "starter", maps = { 2521, 2665 }, required = { 6291 }, also = {} },
}

Pages.byID = {}
local byMap = {}
for _, page in ipairs(Pages.list) do
  Pages.byID[page.id] = page
  for _, map in ipairs(page.maps) do byMap[map] = page end
end

function Pages.of(uiMapID) return byMap[uiMapID] end

local function has(list, id)
  for _, v in ipairs(list) do
    if v == id then return true end
  end
  return false
end

function Pages.isHome(uiMapID, speciesID)
  local page = byMap[uiMapID]
  if not page then return Pages.TUNABLE.homeWithoutPage end
  return has(page.required, speciesID) or has(page.also, speciesID)
end
