-- The decor: every piece that can stand in a chamber, and the sets. Implements
-- docs/design/owner-forks.md#decided-beyond-fishing-2026-12-01: "visiting zones unlocks themed tank biomes and decor", and
-- dungeon clears "unlock rare decor". The rules are K36, K54 and docs/design/gdd.md:514-523; Sim/Decor.lua applies them.
-- Pure data; the TOC loads it after Data/Constants.lua, Data/Catalog.lua and Data/Pages.lua.
local _, ns = ...

-- TUNABLE [T]: what no document gives. So is the size of each piece below, by what it is, and the icon that stands in for one
-- that has none of its own.
local TUNE = {
  -- K54 gives the range alone, 50 to 5,000 Glimmer. Each size costs about three times the one before, up to K54's most.
  price = { small = 250, medium = 750, large = 2000, centrepiece = 5000 },
}

local ASSETS, FISHING = "docs/research/wow-assets.md:", "docs/research/forever-fishing.md:"
local SHORE = "docs/research/boss-and-shore-assets.md:"

-- What a piece shows where its model does not load (gdd.md:514): an icon of the client's own tables, or that of an item.
local function icon(fileID, line) return { file = fileID, src = ASSETS .. line } end
local function iconOf(itemID)
  return { file = ns.Catalog.byID[itemID].icon, src = "AzerothAquarium/Data/Catalog.lua, item " .. itemID }
end

-- A piece by the fileID of its model, which has its line in ASSETS or in another document of the research.
local function model(fileID, line, size, art, document)
  return { id = fileID, kind = "model", size = size, src = (document or ASSETS) .. line, icon = art.file, iconSrc = art.src }
end
-- A piece that is an item's icon alone, because no model for it is known. line: the item's, in FISHING.
local function flat(itemID, line, size)
  local art = iconOf(itemID)
  return { id = "icon:" .. itemID, kind = "icon", size = size, src = FISHING .. line, icon = art.file, iconSrc = art.src }
end

-- Each set, with the one source that all of it comes from (gdd.md:516-523), and the rung that ships that source: the stall with
-- 2 (gdd.md:929), and postcards, relics and the Extravaganza's plaques with 7 (gdd.md:966).
local SETS = {
  { id = "westfall", source = "postcard", rung = 7, pieces = {
    model(190677, 295, "large", iconOf(6352)), -- wrecked rowboat
    model(199713, 296, "small", iconOf(6357)), -- floating barrel
    model(200891, 297, "small", icon(134249, 340)), -- ship's bell; the icon is a lantern
  } },
  { id = "bootyBay", source = "stall", rung = 2, pieces = {
    model(189093, 319, "small", icon(132931, 344)), -- fishing pole
    model(189092, 320, "small", icon(132596, 336)), -- tackle box
    model(189091, 321, "medium", icon(1053359, 182)), -- fish rack
  } },
  { id = "azshara", source = "postcard", rung = 7, pieces = {
    model(201331, 305, "small", icon(134431, 342)), -- starfish; the icon is a shell
  } },
  { id = "darkshore", source = "postcard", rung = 7, pieces = {
    model(201568, 315, "centrepiece", icon(970830, 177)), -- sea-monster carcass; the icon is of fish bones
    model(191096, 317, "small", icon(134249, 340)), -- night elf lantern, blue
  } },
  { id = "stranglethorn", source = "plaque", rung = 7, pieces = { -- a tournament fish's
    model(190304, 312, "large", icon(133898, 150)), -- serpent statue; the icon is an eel
  } },
  { id = "blackfathom", source = "relic", rung = 7, pieces = {
    model(201452, 311, "large", icon(134122, 341)), -- naga priestess statue; the icon is a pearl
    -- The second piece of K65's two. Its ID is not known yet, so nobody can have it, and the set cannot be complete.
    { held = true, kind = "model", src = "docs/design/gdd.md:514", icon = 134120, iconSrc = ASSETS .. 341 },
  } },
}

-- TUNABLE [T]: what the stall sells beside the Booty Bay docks, so that it changes each day (owner-forks.md, V12) and has a
-- keepsake for each of the ten milestone offers. The owner may change this list until rung 2 ships; after that the saves have its
-- ids. No decided plan has any of these pieces, since a piece has one source (docs/design/consolidation.md, D3), and each id is a
-- number, for ns.Offers.checkPools takes no keepsake that is none.
local STALL = {
  model(201490, 333, "large", icon(1686581, 337)), -- Darkshore anchor. The icon is only Listed there: to be seen in the client
  model(200952, 288, "large", icon(132596, 336)), -- Ahn'Qiraj chest
  model(219372, 333, "medium", icon(132594, 336)), -- treasure chest, a third
  model(195179, 333, "medium", iconOf(21228)), -- chest, VRS_Chest_01; the icon is a trunk
  model(201292, 254, "medium", icon(134433, 342), SHORE), -- coral tree, another; the icon is a shell
  model(200819, 298, "small", iconOf(3820)), -- underwater plant; the icon is Stranglekelp, as for the next two
  model(200822, 299, "small", iconOf(3820)), -- underwater plant, another
  model(194204, 254, "small", iconOf(3820), SHORE), -- Borean seaweed
  model(189085, 333, "small", iconOf(19803)), -- fish, blue; the icon is a Blue Striped Racer
  model(189086, 333, "small", iconOf(6303)), -- fish, green; the icon is a mackerel
}

-- TUNABLE [T]: what a page's second star brings beside its pay, "the page's own decor piece" (gdd.md:191, K12). No model is known
-- for the postcard frame of gdd.md:640, so it is flat, with the first fish that the page lists, or INV_Misc_Fish_02 where it lists
-- none. The owner may change this too until rung 2 ships.
local NO_FISH = icon(133888, 140)
local function pieceOf(page) return "page:" .. page.id end
local PAGES = {}
for i, page in ipairs(ns.Pages.all) do
  local art = page.required[1] and iconOf(page.required[1]) or NO_FISH
  PAGES[i] = { id = pieceOf(page), kind = "icon", size = "small", src = "docs/design/gdd.md:191", icon = art.file, iconSrc = art.src }
end

-- The pieces outside of a set. Data/Finds.lua names the first two lists by these ids (gdd.md:474-475), and its rung is 2.
local LOOSE = {
  { source = "finds", rung = 2, pieces = {
    model(190400, 314, "medium", iconOf(6301)), -- skull pile
    model(196976, 286, "medium", iconOf(6356)), -- treasure chest
    model(196982, 287, "medium", icon(132596, 336)), -- treasure chest, another
    model(200829, 300, "small", iconOf(3820)), -- seaweed
    model(196998, 291, "medium", iconOf(7973)), -- giant clam, open
    model(196999, 292, "medium", iconOf(5524)), -- giant clam, closed
    flat(6455, 285, "small"), -- Old Wagonwheel
    flat(6352, 257, "small"), -- Waterlogged Crate
    flat(6307, 260, "small"), -- Message in a Bottle
  } },
  { source = "coins", rung = 2, pieces = { -- at 10, 20 and 30 coins (K61)
    model(200137, 290, "small", iconOf(286304)), -- gold pile, small; the icon is a copper coin
    model(200136, 289, "medium", iconOf(286263)), -- gold pile, medium; a silver coin
    model(200135, 333, "large", iconOf(286279)), -- gold pile, large; a gold coin
  } },
  { source = "stall", rung = 2, pieces = STALL },
  { source = "page", rung = 2, pieces = PAGES },
  -- Of the Heritage Reef (docs/design/feats.md:292 and :299) only the two that gdd.md:520 names, so that no set takes them. The
  -- rest of it, and all other display decor, comes with what earns it.
  { source = "Feats", rung = 2, pieces = {
    model(201354, 303, "small", iconOf(5524)), -- coral; the icon is a clam
    model(201355, 302, "medium", iconOf(5523)), -- coral tree; another clam
  } },
}

-- rows: every piece once, { id, kind, size, set, source, price, display, rung, held, src, icon, iconSrc }.
--   id      what the save holds, so it never changes: a fileID for SetModelByFileID, "icon:" .. itemID, or "page:" and the page's
--           id. nil while it is held
--   kind    "model", or "icon" for one that is always flat
--   set     the id of its set, or nil. No display decor is in one
--   price   Glimmer. Only the stall sells (docs/design/consolidation.md, D3), so for a piece of another source it is a value and
--           no offer. nil for display decor, which is earned and never sold
--   display whether it costs no Comfort and counts toward nothing: K36 has the sources
-- sets: { id, source, rung, pieces = its rows }, in the order of gdd.md:518-523.
-- pagePiece(pageID): the id of the piece that this page's second star brings, or nil if there is no such page.
-- unscored: the sources whose pieces never count for a feat (docs/design/feats.md:100).
ns.DecorData = { provisional = true, TUNE = TUNE, sets = SETS, rows = {}, byID = {},
  unscored = { holiday = true, ["Night Watch"] = true } }

local isDisplay = {}
for _, source in ipairs(ns.K.K36.displayDecorSources) do isDisplay[source] = true end

for _, groups in ipairs({ SETS, LOOSE }) do
  for _, group in ipairs(groups) do
    for _, piece in ipairs(group.pieces) do
      piece.set, piece.source, piece.rung, piece.display = group.id, group.source, group.rung, isDisplay[group.source] == true
      if not piece.held then
        piece.price = not piece.display and TUNE.price[piece.size] or nil
        ns.DecorData.byID[piece.id] = piece
      end
      ns.DecorData.rows[#ns.DecorData.rows + 1] = piece
    end
  end
end

function ns.DecorData.pagePiece(id)
  local page = ns.Pages.byID[id]
  return page and pieceOf(page)
end
