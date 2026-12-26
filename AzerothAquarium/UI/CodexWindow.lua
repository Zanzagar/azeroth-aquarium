-- The Codex, v0: the seven starter pages with their stars, and every species the player has caught or still has to find. It is the
-- first tab of the journal; while it is the only one there is no row of tabs.
-- Implements docs/design/brief.md#decided-gdd-plan-2026-12-01 (docs/design/gdd.md section 6.7 and the Codex row of section 8). Its look
-- is docs/design/ui-style.md section 3, "Codex", with rows 1, 9, 10 and 23. What it shows comes from ns.Living.CodexPage, CodexSpecies
-- and CodexSummary (docs/design/living-barrel.md section 4), never from the save itself, and it changes nothing there. In citations
-- UI/ is Blizzard's Forever source, as in ui-style.md's path keys.
-- Evidence: stub-verified only (tests/test_codexwindow.lua). How it looks is for ui-style.md section 9's probes.
--
-- ns.CodexWindow (call with a dot):
--   Toggle()
--   Show()     on the page of the zone the player is in, or else on all species
--   Hide()
local _, ns = ...
local Env, Kit = ns.Env, ns.Kit

local CodexWindow = {}
ns.CodexWindow = CodexWindow
ns.RegisterModule("CodexWindow", CodexWindow)

-- Every text of this file.
local L = {
  TITLE = "Codex",
  SPECIES = "Species", OF = "%d/%d",
  STARTER = "Starter waters", ALL = "All species",
  SEASONS = "Seasons: returns every year",
  STARS = "%d of %d stars",
  STAR = { "1 star: Charted", "2 stars: Surveyed, each fish at Hefty or better", "3 stars: its Legend, arrives with R7" },
  REWARD = { "1 star: %d Glimmer, %d XP", "2 stars: %d Glimmer, %d XP" }, -- none for the third before its rung
  NEXT = "Next missing: %s, %s",
  UNKNOWN = "?", NOT_YET = "Not caught yet",
  CAUGHT = "Caught so far: %d", CAUGHT_BEFORE = "Caught so far: %d, all before the Living Barrel",
  WEIGHT = "Best weight: %s", GRADE = "Best grade: %s", GRADES = "Grades seen: %s", SHEENS = "Sheens seen: %s",
  FIRST = "First caught in %s, %s", FIRST_IN = "First caught in %s", FIRST_ON = "First caught on %s",
  FAVOR = "Tide's Favor",
}

-- TUNABLE: numbers that no document gives. Provisional defaults.
local TUNABLE = {
  provisional = true,
  width = 920, height = 606, -- as wide as the Keeper's Path (ui-style.md section 3), as high as Blizzard's own collections
  listPad = 6, listTop = 30, -- round the lines of the list, and above the first, for their head
  textLeft = 12, nameTop = 8, starsBottom = 6, -- in a line of the list
  gap = 3, -- between the list and the page
  margin = 16, -- of the page, and between the card and the fish
  nameTopOnCard = 25, -- as Blizzard's own head on that card
  under = 8, -- between the name, the stars and the reward
  cellWidth = 163, cellHeight = 57, -- four fish side by side on the page, and the 56 of a frame with a gap
  nameGap = 8, nameWidth = 100, -- the name beside a fish: three lines are as high as the 50 of its slot
  pageColumns = 2, allColumns = 4, -- 27 fish and the seasonal two fit without a pager
  allTop = 44, seasonsGap = 22, -- under the two heads
}
CodexWindow.TUNABLE = TUNABLE

local BOOK = 133741 -- INV_Misc_Book_09 (ui-style.md section 3, "Window map")
local LINE_WIDTH, LINE_HEIGHT = 209, 46 -- the art of Blizzard's collection lists (row 9)
local CARD = "Profession-overview-card-generic-Fishing"
local CARD_WIDTH, CARD_HEIGHT = 225, 275 -- (row 23)
local SELECT = 1115 -- SOUNDKIT.U_CHAT_SCROLL_BUTTON (UI/Blizzard_SharedXML/Mainline/SoundKitConstants.lua:68), by row 9

-- Older pictures of Blizzard's for a client without the newer ones (ui-style.md Rule 7), each with its fileID in the client's file manifest.
local MARBLE = "Interface\\FrameGeneral\\UI-Background-Marble" -- 374154, in its own insets
local LIGHT = "Interface\\QUESTFRAME\\UI-QuestLogTitleHighlight" -- 136809, on its friends list
local OLD_STAR = "Interface\\Common\\ReputationStar" -- 838818 (UI/Blizzard_UIPanels_Game/Camelot/ReputationFrame.xml:66-68)
local OLD_BORDER = "Interface\\Common\\WhiteIconFrame" -- 651080, on its square item buttons
local OLD_SLOT = "Interface\\Buttons\\UI-Quickslot2" -- 130841, 64 wide on a button of 37 (UI/Blizzard_ItemButton/Shared/ItemButtonTemplate.xml:73)

local frame, count, lines, pageView, allView -- made at the first Show
local shown -- the id of the page in view, or nil for all species

-- A frame of one of Blizzard's templates, or nil when the client lacks it. A client that could not say may still refuse it.
local function make(parent, template)
  if not Kit.HasTemplate(template) then return nil end
  local ok, made = pcall(CreateFrame, "Frame", nil, parent, template)
  return ok and made or nil
end

-- A zone in the client's words, else in those of its page, or nil. 0 is a map that nobody knew.
local function zoneOf(map)
  local info = map > 0 and Env.call("C_Map.GetMapInfo", map)
  if info and info.name and info.name ~= "" then return info.name end
  local page = ns.Pages.of(map)
  return page and page.name
end

-- Text that starts at the left of its width and ends in dots where that is too short.
local function oneLine(parent, font, width)
  local text = parent:CreateFontString(nil, "ARTWORK", font)
  text:SetWidth(width)
  text:SetJustifyH("LEFT")
  text:SetWordWrap(false)
  return text
end

-- Stars ----------------------------------------------------------------------------------------------------------------
local STAR, NO_STAR = "auctionhouse-icon-favorite", "auctionhouse-icon-favorite-off"
local FAINT = 0.18 -- how strong the uncollected things of Blizzard's collections are drawn (row 10)

-- Three stars in a row. row:SetStars(filled, total) shows them. Blizzard's grid (row 23) makes a row as it comes: its stride is how
-- many stand in one column, so it stays 1 (UI/Blizzard_SharedXML/LayoutFrame.lua:553-559, GridLayoutUtil.lua:104-108).
local function buildStars(parent)
  local hasArt = Kit.HasAtlas(STAR) and Kit.HasAtlas(NO_STAR)
  local row = hasArt and make(parent, "TalentFrameStarGridTemplate")
  if row then return row end
  row = CreateFrame("Frame", nil, parent)
  row:SetSize(64, 18) -- as that grid's: each star is 20 x 18, and 2 lie between two of them
  local stars = {}
  for i = 1, #L.STAR do
    stars[i] = row:CreateTexture(nil, "ARTWORK")
    stars[i]:SetSize(20, 18)
    stars[i]:SetPoint("LEFT", (i - 1) * 22, 0)
  end
  function row:SetStars(filled)
    for i, star in ipairs(stars) do
      if hasArt then
        star:SetAtlas(i <= filled and STAR or NO_STAR)
      else
        star:SetTexture(OLD_STAR)
        star:SetTexCoord(0.5, 1, 0.5, 1)
        star:SetDesaturated(i > filled)
        star:SetAlpha(i > filled and FAINT or 1)
      end
    end
  end
  return row
end

-- While the mouse is over owner: the stars of a page in words, since a font may have no star (ui-style.md section 6).
local function tellStars(owner, stars)
  Kit.Tooltip(owner, function(tooltip)
    Env.call("GameTooltip_SetTitle", tooltip, L.STARS:format(stars, #L.STAR))
    for _, words in ipairs(L.STAR) do Env.call("GameTooltip_AddNormalLine", tooltip, words) end
  end)
end

-- The list on the left ---------------------------------------------------------------------------------------------------
local draw

-- One line. id: a page's, or nil for all species.
local function buildLine(parent, index, id, words)
  local button = CreateFrame("Button", nil, parent)
  local line = { id = id, button = button }
  button:SetSize(LINE_WIDTH, LINE_HEIGHT)
  button:SetPoint("TOPLEFT", TUNABLE.listPad, -TUNABLE.listTop - (index - 1) * LINE_HEIGHT)
  button:SetScript("OnClick", function()
    Kit.Sound(SELECT)
    ns.Away.Presence("click") -- as on every button of ours (UI/Kit.lua)
    shown = id
    draw()
  end)
  local ground = button:CreateTexture(nil, "BACKGROUND")
  ground:SetAllPoints(button)
  Kit.Atlas(ground, "PetList-ButtonBackground", MARBLE)
  if Kit.HasAtlas("PetList-ButtonHighlight") then
    button:SetHighlightAtlas("PetList-ButtonHighlight")
  else
    button:SetHighlightTexture(LIGHT, "ADD")
  end
  line.chosen = button:CreateTexture(nil, "OVERLAY")
  line.chosen:SetAllPoints(button)
  if not Kit.Atlas(line.chosen, "PetList-ButtonSelect", LIGHT) then line.chosen:SetBlendMode("ADD") end
  local name = oneLine(button, "FriendsFont_Normal", LINE_WIDTH - 2 * TUNABLE.textLeft)
  name:SetPoint("TOPLEFT", TUNABLE.textLeft, -TUNABLE.nameTop)
  name:SetText(words)
  if id then
    line.stars = buildStars(button)
    line.stars:SetPoint("BOTTOMLEFT", TUNABLE.textLeft, TUNABLE.starsBottom)
  end
  return line
end

local function buildList(f)
  local ground = make(f, "InsetFrameTemplate") or CreateFrame("Frame", nil, f)
  ground:SetPoint("TOPLEFT", 4, -60) -- beside the page, whose place is Blizzard's (buildGround)
  ground:SetPoint("BOTTOMLEFT", 4, 5)
  ground:SetWidth(LINE_WIDTH + 2 * TUNABLE.listPad)
  local head = ground:CreateFontString(nil, "ARTWORK", "GameFontNormal")
  head:SetPoint("TOPLEFT", TUNABLE.textLeft, -TUNABLE.nameTop)
  head:SetText(L.STARTER)
  lines = {}
  for i, page in ipairs(ns.Pages.list) do lines[i] = buildLine(ground, i, page.id, zoneOf(page.maps[1])) end
  lines[#lines + 1] = buildLine(ground, #lines + 1, nil, L.ALL)
  return ground
end

-- One fish ---------------------------------------------------------------------------------------------------------------

-- The names that the bits of a mask stand for, the lowest bit first (docs/design/living-barrel.md section 1).
local SHEENS = { "Opaline", "Gleam", "Ghost" }
local function marked(mask, names)
  local seen = {}
  for i, name in ipairs(names) do
    if math.floor(mask / 2 ^ (i - 1)) % 2 == 1 then seen[#seen + 1] = name end
  end
  return table.concat(seen, ", ")
end

-- The day of a server time in the player's own way of writing it, or nil: 0 is a time that nobody knew.
local function dayOf(ts)
  local t = ts > 0 and Env.call("date", "*t", ts)
  return t and Env.call("FormatShortDate", t.day, t.month, t.year % 100) or nil
end

-- Where and when the first one was caught, as far as that is known.
local function firstOf(first)
  local zone, day = zoneOf(first.map), dayOf(first.ts)
  if zone and day then return L.FIRST:format(zone, day) end
  return zone and L.FIRST_IN:format(zone) or day and L.FIRST_ON:format(day) or ""
end

-- What is known of a species (a row of ns.Codex). Bad luck shows here alone, never on the page (docs/design/
-- brief.md#decided-lean-ups-2026-12-01), and only this species' own counter: the others are the whole account's.
local function tellSpecies(tooltip, row)
  local function add(words) -- "" is not known
    if words ~= "" then Env.call("GameTooltip_AddNormalLine", tooltip, words) end
  end
  if row.caught == 0 then
    Env.call("GameTooltip_SetTitle", tooltip, L.UNKNOWN)
    add(L.NOT_YET)
    return
  end
  local best, GRADES = row.best, ns.Resident.GRADES
  local grades, sheens = marked(row.grades, GRADES), marked(row.sheens, SHEENS)
  Env.call("GameTooltip_SetTitle", tooltip, Env.itemName(row.item))
  add((row.live > 0 and L.CAUGHT or L.CAUGHT_BEFORE):format(row.caught)) -- a star asks for a live catch (K70)
  add(best.w > 0 and L.WEIGHT:format(Kit.Weight(best.w)) or "")
  add(best.grade > 0 and L.GRADE:format(GRADES[best.grade]) or "")
  add(grades ~= "" and L.GRADES:format(grades) or "")
  add(sheens ~= "" and L.SHEENS:format(sheens) or "")
  add(firstOf(row.first))
  add(L.FAVOR)
  for _, counter in ipairs(ns.Living.Favor(row.item)) do
    if counter.id == "prize" then Kit.FavorLines(tooltip, { counter }) end
  end
end

-- Blizzard's collection slot (row 10): sizes, places, corners and strength of each picture as in CollectionsSpellButtonTemplate (UI/
-- Blizzard_Collections/Shared/Blizzard_CollectionTemplates.xml:64-147), and the colours of the name and of its shadow as in the toy box
-- (UI/Blizzard_Collections/Mainline/Blizzard_ToyBox.lua:364-396).
local BORDER = "collections-itemborder-"
local GOLD, BROWN = { 1, 0.82, 0 }, { 0.33, 0.27, 0.20 }

local function buildCell(parent, x, y)
  local slot = CreateFrame("Frame", nil, parent)
  slot:SetSize(50, 50)
  slot:SetPoint("TOPLEFT", x, -y)
  local cell = { slot = slot, caught = {}, missing = {} } -- the pictures that show only on a caught fish, and only on a missing one
  local function picture(group, layer, w, h, up)
    local texture = slot:CreateTexture(nil, layer)
    texture:SetSize(w, h)
    texture:SetPoint("CENTER", 0, up)
    group[#group + 1] = texture
    return texture
  end
  cell.icon = picture(cell.caught, "ARTWORK", 42, 42, 1)
  cell.icon:SetTexCoord(0.04347826, 0.95652173, 0.04347826, 0.95652173)
  cell.silhouette = picture(cell.missing, "ARTWORK", 42, 41, 2)
  cell.silhouette:SetTexCoord(0.063, 0.938, 0.063, 0.917)
  cell.silhouette:SetDesaturated(true)
  cell.silhouette:SetAlpha(FAINT)
  if Kit.HasAtlas(BORDER .. "collected") and Kit.HasAtlas(BORDER .. "uncollected") then
    picture(cell.caught, "OVERLAY", 56, 56, 0):SetAtlas(BORDER .. "collected")
    picture(cell.missing, "OVERLAY", 50, 50, 2):SetAtlas(BORDER .. "uncollected")
  else
    local border = picture(cell.caught, "OVERLAY", 42, 42, 1)
    border:SetTexture(OLD_BORDER)
    border:SetVertexColor(unpack(GOLD))
    picture(cell.missing, "OVERLAY", 73, 73, 1):SetTexture(OLD_SLOT) -- 64 / 37 of the icon
  end
  if Kit.HasAtlas(BORDER .. "uncollected-innerglow") then
    local glow = picture(cell.missing, "ARTWORK", 42, 41, 2)
    glow:SetAtlas(BORDER .. "uncollected-innerglow")
    glow:SetAlpha(FAINT)
  end
  cell.name = slot:CreateFontString(nil, "ARTWORK", "GameFontNormal")
  cell.name:SetPoint("LEFT", slot, "RIGHT", TUNABLE.nameGap, 3)
  cell.name:SetWidth(TUNABLE.nameWidth)
  cell.name:SetJustifyH("LEFT")
  cell.name:SetMaxLines(3)
  return cell
end

local function drawCell(cell, row)
  local caught, icon = row.caught > 0, Env.itemIcon(row.item)
  cell.icon:SetTexture(icon)
  cell.silhouette:SetTexture(icon)
  for _, picture in ipairs(cell.caught) do picture:SetShown(caught) end
  for _, picture in ipairs(cell.missing) do picture:SetShown(not caught) end
  cell.name:SetText(caught and Env.itemName(row.item) or L.UNKNOWN)
  cell.name:SetTextColor(unpack(caught and GOLD or BROWN))
  cell.name:SetShadowColor(0, 0, 0, caught and 1 or 0.33)
  Kit.Tooltip(cell.slot, function(tooltip) tellSpecies(tooltip, row) end)
  cell.slot:Show()
end

-- The page on the right --------------------------------------------------------------------------------------------------

-- A grid of fish. Returns the function that fills it with these rows of ns.Codex.
local function buildGrid(parent, columns, left, top)
  local cells = {}
  return function(rows)
    for i, row in ipairs(rows) do
      local column, line = (i - 1) % columns, math.floor((i - 1) / columns)
      cells[i] = cells[i] or buildCell(parent, left + column * TUNABLE.cellWidth, top + line * TUNABLE.cellHeight)
      drawCell(cells[i], row)
    end
    for i = #rows + 1, #cells do cells[i].slot:Hide() end
  end
end

-- What the next star of a page pays, once, or "". Only the rule is ns.Codex's here: what is caught comes from ns.Living.
local function rewardOf(view)
  local star = view.stars + 1
  if not L.REWARD[star] then return "" end
  return L.REWARD[star]:format(ns.Codex.reward(false, { id = view.id, from = view.stars, to = star }))
end

local function buildPage(ground)
  local f = CreateFrame("Frame", nil, ground)
  f:SetAllPoints(ground)
  local card = CreateFrame("Frame", nil, f)
  card:SetSize(CARD_WIDTH, CARD_HEIGHT)
  card:SetPoint("TOPLEFT", TUNABLE.margin, -TUNABLE.margin)
  if Kit.HasAtlas(CARD) then
    local art = card:CreateTexture(nil, "BACKGROUND")
    art:SetAllPoints(card)
    art:SetAtlas(CARD)
  end
  local name = card:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
  name:SetPoint("TOP", 0, -TUNABLE.nameTopOnCard)
  name:SetWidth(CARD_WIDTH - 2 * TUNABLE.margin)
  name:SetWordWrap(false)
  local stars = buildStars(card)
  stars:SetPoint("TOP", name, "BOTTOM", 0, -TUNABLE.under)
  local reward = card:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
  reward:SetPoint("TOP", stars, "BOTTOM", 0, -TUNABLE.under)
  local missing = oneLine(f, "GameFontNormal", TUNABLE.allColumns * TUNABLE.cellWidth)
  missing:SetPoint("TOPLEFT", card, "BOTTOMLEFT", 0, -TUNABLE.margin)
  local setFish = buildGrid(f, TUNABLE.pageColumns, 2 * TUNABLE.margin + CARD_WIDTH, TUNABLE.margin)
  function f:Draw(view)
    local zone = zoneOf(ns.Pages.byID[view.id].maps[1])
    name:SetText(zone)
    stars:SetStars(view.stars, #L.STAR)
    tellStars(stars, view.stars)
    reward:SetText(rewardOf(view))
    setFish(view.rows)
    missing:SetText(view.missing and L.NEXT:format(Env.itemName(view.missing), zone) or "")
  end
  return f
end

local function buildAll(ground)
  local f = CreateFrame("Frame", nil, ground)
  f:SetAllPoints(ground)
  local function head(font, words, top)
    local text = f:CreateFontString(nil, "ARTWORK", font)
    text:SetPoint("TOPLEFT", TUNABLE.margin, -top)
    text:SetText(words)
  end
  local perLine = TUNABLE.allColumns
  local below = TUNABLE.allTop + math.ceil(#ns.Living.CodexSpecies().rows / perLine) * TUNABLE.cellHeight
  head("GameFontNormalLarge", L.ALL, TUNABLE.margin)
  head("GameFontNormal", L.SEASONS, below)
  local setFish = buildGrid(f, perLine, TUNABLE.margin, TUNABLE.allTop)
  local setSeasons = buildGrid(f, perLine, TUNABLE.margin, below + TUNABLE.seasonsGap)
  function f:Draw(view)
    setFish(view.rows)
    setSeasons(view.seasons)
  end
  return f
end

-- The place on the window's edges is the template's own (UI/Blizzard_SharedXML/Mainline/SharedCollectionTemplates.xml:56-60).
local function buildGround(f, list)
  local ground = make(f, "CollectionsBackgroundTemplate")
  if not ground then
    ground = CreateFrame("Frame", nil, f)
    local marble = ground:CreateTexture(nil, "BACKGROUND")
    marble:SetAllPoints(ground)
    marble:SetTexture(MARBLE)
  end
  ground:ClearAllPoints()
  ground:SetPoint("TOPLEFT", list, "TOPRIGHT", TUNABLE.gap, 0)
  ground:SetPoint("BOTTOMRIGHT", -6, 5)
  return ground
end

-- The window -------------------------------------------------------------------------------------------------------------

-- "Species 12/27", as CollectionsCountTemplate has it (UI/Blizzard_Collections/Shared/Blizzard_CollectionTemplates.xml:38-60).
local function buildCount(f)
  local well = make(f, "InsetFrameTemplate3") or CreateFrame("Frame", nil, f)
  well:SetSize(130, 20)
  well:SetPoint("TOPLEFT", 70, -35)
  local label = well:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
  label:SetPoint("LEFT", 10, 0)
  label:SetText(L.SPECIES)
  local number = well:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  number:SetPoint("RIGHT", -10, 0)
  return number
end

local function build()
  frame = Kit.Window("AzerothAquariumCodex", L.TITLE, BOOK, TUNABLE.width, TUNABLE.height)
  count = buildCount(frame)
  local ground = buildGround(frame, buildList(frame))
  pageView, allView = buildPage(ground), buildAll(ground)
end

function draw()
  local summary = ns.Living.CodexSummary()
  count:SetText(L.OF:format(summary.caught, summary.total))
  for _, line in ipairs(lines) do
    line.chosen:SetShown(line.id == shown)
    if line.id then
      local stars = ns.Living.CodexPage(line.id).stars
      line.stars:SetStars(stars, #L.STAR)
      tellStars(line.button, stars)
    end
  end
  pageView:SetShown(shown ~= nil)
  allView:SetShown(shown == nil)
  if shown then pageView:Draw(ns.Living.CodexPage(shown)) else allView:Draw(ns.Living.CodexSpecies()) end
end

-- The page of the zone the player is in, or nil: it has none, or the client does not say which it is.
local function pageHere()
  local map = Env.call("C_Map.GetBestMapForUnit", "player")
  local page = not Env.isSecret(map) and ns.Pages.of(map)
  return page and page.id or nil
end

-- Escape and the red X hide the frame itself, so the frame is what knows.
local function isShown() return frame ~= nil and frame:IsShown() end

function CodexWindow.Show()
  if isShown() then return end
  if not frame then build() end
  shown = pageHere()
  draw()
  frame:Show()
end

function CodexWindow.Hide()
  if frame then frame:Hide() end
end

function CodexWindow.Toggle()
  if isShown() then CodexWindow.Hide() else CodexWindow.Show() end
end

function CodexWindow:OnAddonLoaded()
  ns.bus:On("LIVING_CHANGED", function()
    if isShown() then draw() end
  end)
end
