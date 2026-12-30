-- UI/CodexWindow: Codex v0, the starter pages with their stars and the 27 species (docs/design/brief.md#decided-gdd-plan-2026-12-01;
-- docs/design/ui-style.md, "Codex", gives its look). It is read as the player reads it, by its texts, pictures and tooltips, on the
-- real ns.Living and ns.Codex over a save that the real Codex wrote. Stub-verified only: how it looks is for ui-style.md section 9.
-- In citations UI/ is Blizzard's Forever source, as in tests/stubs/wow_env.lua.
local T = ...
local W = dofile("tests/stubs/wow_env.lua")

local SMALLFISH, MACKEREL, SQUID, BASS = 6291, 6303, 13755, 13756
local SOUND, HEFTY = 3, 4 -- grades
local ELWYNN, DUROTAR = 1429, 1411
local NOW = 1795000000 -- the server's time
local CAUGHT = os.time({ year = 2026, month = 11, day = 14, hour = 12 }) -- noon where the player is

-- What the window uses of the addon, in the TOC's order. The whole addon takes 30 ms to load, and each test wants a client of
-- its own; "A login" at the end runs the whole.
local FILES = {}
for _, path in ipairs({ "Core/Init", "Core/Util", "Core/EventBus", "Core/Clock", "Core/Log", "Sim/Genetics", "Sim/Rolls",
  "Sim/Classify", "Sim/Pity", "Sim/Resident", "Sim/CatchRoll", "Sim/Codex", "Sim/KeepRule", "Sim/Aquarium", "Sim/Care",
  "Sim/Rested", "Sim/Production", "Sim/Motes", "Sim/Keeper", "Sim/Game",
  "Sim/Bank", "Sim/Offers", "Sim/Talents", "Sim/Orders", "Sim/Pantry", "Sim/Companions", "Sim/Collections", "Sim/Decor",
  "Sim/Stall", "Sim/Feats", "Sim/Path", "Data/Constants", "Data/Catalog", "Data/Genes",
  "Data/Species", "Data/Pages", "Data/KeeperPath", "Data/Talents", "Data/Decor", "Adapters/WoWEnv", "Adapters/Living", "UI/Kit", "UI/CodexWindow" }) do
  FILES[#FILES + 1] = assert(loadfile("AzerothAquarium/" .. path .. ".lua"))
end

-- A client that is logged in on an empty save, in no zone that has a page. opts:
--   map      the map the player is on
--   zones    { [map] = the client's name of it }: Elwynn Forest alone
--   lacks    names of templates and atlases that the client says it does not have
--   silent   the client cannot say which templates it has
--   future   this account's save was written by a newer addon
-- c.sounds lists the sounds played, c.presence what was told to ns.Away.
local function client(opts)
  opts = opts or {}
  local env, ctl = W.new()
  local lacks, zones = {}, opts.zones or { [ELWYNN] = "Elwynn Forest" }
  for _, name in ipairs(opts.lacks or {}) do lacks[name] = true end
  local c = { env = env, ctl = ctl, strings = {}, frames = {}, textures = {}, sounds = {}, presence = {} }
  ctl.serverTime, ctl.zone.map = NOW, opts.map
  ctl.api("PlaySound", function(kit) c.sounds[#c.sounds + 1] = kit end)
  ctl.api("C_XMLUtil.GetTemplateInfo", function(name) if not lacks[name] then return {} end end)
  ctl.api("C_Texture.GetAtlasInfo", function(name) if not lacks[name] then return {} end end)
  ctl.api("C_Map.GetMapInfo", function(map) if zones[map] then return { mapID = map, name = zones[map] } end end)
  ctl.api("C_Map.GetBestMapForUnit", function(unit) if unit == "player" then return ctl.zone.map end end)
  -- As the client's own for enUS (UI/Blizzard_SharedXML/TimeUtil.lua:485-499).
  ctl.api("FormatShortDate", function(day, month, year) return ("%d/%d/%02d"):format(month, day, year) end)
  local create = env.CreateFrame
  function env.CreateFrame(ftype, name, parent, template)
    if lacks[template] then error("CreateFrame: the client has no template " .. template, 2) end
    local frame = create(ftype, name, parent, template)
    c.frames[#c.frames + 1] = frame
    rawset(frame, "__template", template)
    local makeString, makeTexture = frame.CreateFontString, frame.CreateTexture
    rawset(frame, "CreateFontString", function(self, sname, layer, font)
      local s = makeString(self, sname, layer, font)
      c.strings[#c.strings + 1] = s
      rawset(s, "__font", font)
      return s
    end)
    rawset(frame, "CreateTexture", function(self, tname, layer)
      local t = makeTexture(self, tname, layer)
      c.textures[#c.textures + 1] = t
      return t
    end)
    return frame
  end
  if opts.silent then env.C_XMLUtil = nil end

  local ns = {}
  for _, chunk in ipairs(FILES) do setfenv(chunk, env)("AzerothAquarium", ns) end
  c.ns = ns
  ns.Away = { Presence = function(kind) c.presence[#c.presence + 1] = kind end }
  ns.tank = { Sync = function() end }
  ns.bus = ns.EventBus.new(function(err) error(err, 0) end)

  local db = ns.Game.newState()
  db.seed, db.settings = 1, { sound = true, popups = true, keep = { mode = "rule" } }
  if opts.future then db = { schema = 99, codex = "a later addon's", settings = { sound = true } } end
  c.db, ns.db, ns.dbReport, ns.readOnly, env.AzerothAquariumDB = db, db, { future = opts.future }, opts.future, db
  ns.Living.Start()
  for _, name in ipairs(ns.moduleOrder) do
    local module = ns.modules[name]
    if module.OnAddonLoaded then module:OnAddonLoaded() end
  end
  c.codex = ns.CodexWindow
  return c
end

-- A fish into the Codex, as the game writes one: a live, Sound one of a pound from Elwynn unless `over` says otherwise.
local function catch(c, item, over)
  over = over or {}
  local live = over.live ~= false
  c.ns.Codex.record(c.ns.game.db.codex, { item = item, grade = over.grade or live and SOUND or nil, sheen = over.sheen,
    q = 1, w = over.w or 100 }, { map = over.map or ELWYNN, ts = over.ts or CAUGHT, who = 8007 }, live)
end

local WINDOW = "AzerothAquariumCodex"
local function window(c) return rawget(c.env, WINDOW) end

-- What a widget was last told by this method: its arguments, or nothing.
local function last(widget, method)
  for i = #widget.__calls, 1, -1 do
    if widget.__calls[i][1] == method then return unpack(widget.__calls[i], 2) end
  end
end

-- What a texture wears now, an atlas or a file, or nil while it cannot be seen.
local function wears(t)
  if not t:IsVisible() then return nil end
  return last(t, "SetAtlas") or rawget(t, "__texture")
end

-- Where a region lies in the window, worked out from its anchors as the client does: left, right, bottom and top, from the
-- window's top left corner. The stub lays nothing out. [I] A letter's size is a rough guess for each font.
local LETTER = { GameFontNormal = { 6.5, 12 }, GameFontHighlight = { 6.5, 12 }, GameFontNormalLarge = { 9, 16 },
  GameFontNormalSmall = { 5.5, 10 }, GameFontHighlightSmall = { 5.5, 10 }, FriendsFont_Normal = { 6.5, 12 } }
local SIDES = { LEFT = { "left" }, RIGHT = { "right" }, TOP = { nil, "top" }, BOTTOM = { nil, "bottom" }, CENTER = {},
  TOPLEFT = { "left", "top" }, TOPRIGHT = { "right", "top" }, BOTTOMLEFT = { "left", "bottom" }, BOTTOMRIGHT = { "right", "bottom" } }
local function sizeOf(region)
  local w, h = region:GetWidth(), region:GetHeight()
  if region:GetObjectType() ~= "FontString" then return w, h end
  local letter = LETTER[region.__font]
  local long = #region:GetText():gsub("[\128-\191]", "") * letter[1]
  if w == 0 then return long, letter[2] end
  local most = 99
  for _, call in ipairs(region.__calls) do -- the client cuts off what is too long
    if call[1] == "SetWordWrap" and call[2] == false then most = 1 elseif call[1] == "SetMaxLines" then most = call[2] end
  end
  return w, letter[2] * math.min(most, math.ceil(long / w))
end
local function lies(region)
  if rawget(region, "__name") == WINDOW then return 0, region.__w, -region.__h, 0 end
  local at, w, h = {}, sizeOf(region)
  T.truthy(#region.__points > 0, "it has a place")
  for _, p in ipairs(region.__points) do
    local point, to, toPoint, x, y = p[1], region:GetParent(), p[1], 0, 0
    if type(p[2]) == "table" then to, toPoint, x, y = p[2], p[3] or p[1], p[4] or 0, p[5] or 0 elseif p[2] then x, y = p[2], p[3] end
    local left, right, bottom, top = lies(to)
    if point == "ALL" then return left, right, bottom, top end
    local mine, its = SIDES[point], SIDES[toPoint]
    at[mine[1] or "middle"] = x + (its[1] == "left" and left or its[1] == "right" and right or (left + right) / 2)
    at[mine[2] or "centre"] = y + (its[2] == "top" and top or its[2] == "bottom" and bottom or (bottom + top) / 2)
  end
  local left = at.left or at.right and at.right - w or at.middle - w / 2
  local bottom = at.bottom or at.top and at.top - h or at.centre - h / 2
  return left, at.right or left + w, bottom, at.top or bottom + h
end

-- The words that can be seen, from the top down and from the left: { { words, string, left, top }, ... }.
local function texts(c)
  local seen = {}
  for _, s in ipairs(c.strings) do
    local words = rawget(s, "__text")
    if words and words ~= "" and s:IsVisible() then
      local left, _, _, top = lies(s)
      seen[#seen + 1] = { words = words, string = s, left = left, top = top }
    end
  end
  table.sort(seen, function(a, b)
    if a.top ~= b.top then return a.top > b.top end
    return a.left < b.left
  end)
  return seen
end

local STARS = { ["auctionhouse-icon-favorite"] = "*", ["auctionhouse-icon-favorite-off"] = "-" }
-- What a texture shows of the stars: "*" for a filled one, "-" for an outline, or nil when it is none. The older star is one picture
-- for both, so an empty one has lost its colour and most of its strength.
local function starOf(t)
  local art = wears(t)
  if art ~= "Interface\\Common\\ReputationStar" then return art and STARS[art] end
  local grey = last(t, "SetDesaturated")
  T.deepEq({ last(t, "SetTexCoord") }, { 0.5, 1, 0.5, 1 })
  T.eq(t:GetAlpha(), grey and 0.18 or 1)
  return grey and "-" or "*"
end

-- The stars on a frame, from the left: "**-" are two filled ones and an outline. nil when it has none.
local function starsOn(c, frame)
  local stars = {}
  for _, t in ipairs(c.textures) do
    local star = starOf(t)
    if star and t:GetParent():GetParent() == frame then
      local left, _, _, top = lies(t)
      T.eq(t:GetWidth() .. "x" .. t:GetHeight(), "20x18")
      stars[#stars + 1] = { star = star, left = left, top = top }
    end
  end
  table.sort(stars, function(a, b) return a.left < b.left end)
  local row = ""
  for i, s in ipairs(stars) do
    T.eq(s.top, stars[1].top, "in a row")
    T.eq(s.left, stars[1].left + (i - 1) * 22, "2 px between two")
    row = row .. s.star
  end
  return stars[1] and row
end

-- The list on the left, line by line: "Elwynn Forest **-". A line that is chosen has a ">" before it.
local function list(c)
  local lines = {}
  for _, text in ipairs(texts(c)) do
    local button = text.string:GetParent()
    if button:GetObjectType() == "Button" and button:GetWidth() == 209 then
      local stars, chosen = starsOn(c, button), ""
      for _, t in ipairs(c.textures) do if t:GetParent() == button and wears(t) == "PetList-ButtonSelect" then chosen = "> " end end
      lines[#lines + 1] = chosen .. text.words .. (stars and " " .. stars or "")
    elseif text.words == "Starter waters" then
      lines[#lines + 1] = text.words
    end
  end
  return lines
end

-- The button of the list that says this, and a click on it. A button feels the mouse unless it was told not to.
local function button(c, words)
  for _, text in ipairs(texts(c)) do
    local b = text.string:GetParent()
    if text.words == words and b:GetObjectType() == "Button" then return b end
  end
end
local function choose(c, words)
  local b = button(c, words)
  b:GetScript("OnClick")(b, "LeftButton", false)
end

-- The fish on the right, 50 x 50 each: { { cell, name string, left, top }, ... } in the order they are read.
local function cells(c)
  local found = {}
  for _, text in ipairs(texts(c)) do
    local cell = text.string:GetParent()
    if cell:GetObjectType() == "Frame" and cell:GetWidth() == 50 then
      local left, _, _, top = lies(cell)
      found[#found + 1] = { cell = cell, name = text.string, words = text.words, left = left, top = top }
    end
  end
  table.sort(found, function(a, b)
    if a.top ~= b.top then return a.top > b.top end
    return a.left < b.left
  end)
  return found
end
local function names(c)
  local words = {}
  for i, fish in ipairs(cells(c)) do words[i] = fish.words end
  return words
end

-- Everything else that the right side says, from the top down, its stars included.
local function says(c)
  local lines = {}
  for _, text in ipairs(texts(c)) do
    local parent = text.string:GetParent()
    if text.left >= 228 and text.top <= -60 and parent:GetWidth() ~= 50 then
      lines[#lines + 1] = text
      local stars = starsOn(c, parent)
      if stars and #lines == 1 then lines[#lines + 1] = { words = stars } end
    end
  end
  for i, line in ipairs(lines) do lines[i] = line.words end
  return lines
end

-- How high a text of the window stands.
local function topOf(c, words)
  for _, text in ipairs(texts(c)) do if text.words == words then return text.top end end
end

-- What our tooltip says with the mouse over a frame: { "title: text", "normal: text", "bar: 12 of 30", ... }, or nil when none comes up.
local KINDS = { GameTooltip_SetTitle = "title: ", GameTooltip_AddNormalLine = "normal: ", GameTooltip_AddHighlightLine = "white: ",
  GameTooltip_AddDisabledLine = "grey: " }
local function told(c)
  local tooltip, words = rawget(c.env, "AzerothAquariumTooltip"), {}
  if not tooltip or not tooltip:IsShown() then return nil end
  for _, call in ipairs(tooltip.__calls) do
    if call[1] == "SetOwner" then words = {}
    elseif KINDS[call[1]] then words[#words + 1] = KINDS[call[1]] .. call[2]
    elseif call[1] == "GameTooltip_ShowProgressBar" then words[#words + 1] = ("bar: %d of %d"):format(call[4], call[3])
    elseif call[1]:find("^GameTooltip_") or call[1]:find("^Add") or call[1] == "SetText" then
      error("the tooltip says more than this test reads: " .. call[1], 2)
    end
  end
  return words
end
local function tip(c, frame)
  frame:GetScript("OnEnter")(frame)
  return told(c)
end

-- The count well, which stands above the page: "Species 12/27".
local function count(c)
  local words = {}
  for _, text in ipairs(texts(c)) do
    local well = text.string:GetParent()
    if well:GetWidth() == 130 then
      T.eq(rawget(well, "__template"), "InsetFrameTemplate3")
      words[#words + 1] = text.words
    end
  end
  return table.concat(words, " ")
end

T.describe("The window", function()
  T.it("opens and closes by one button, and by Show and Hide", function()
    local c = client()
    c.codex.Hide()
    T.eq(window(c), nil, "nothing to close yet")
    c.codex.Toggle()
    T.eq(window(c):IsShown(), true)
    c.codex.Show()
    T.deepEq(c.sounds, { 839 }, "one window, opened once")
    c.codex.Toggle()
    T.eq(window(c):IsShown(), false)
    c.codex.Hide()
    c.codex.Toggle()
    c.codex.Hide()
    T.eq(window(c):IsShown(), false)
    T.deepEq(c.sounds, { 839, 840, 839, 840 })
  end)

  -- The client hides every frame of UISpecialFrames itself at Escape.
  T.it("is Blizzard's window with a book for its portrait, which Escape and the red X close", function()
    local c = client()
    c.codex.Toggle()
    T.eq(window(c).__template, "PortraitFrameTemplate")
    T.eq(window(c):GetTitleText():GetText(), "Codex")
    T.eq(window(c):GetPortrait():GetTexture(), 133741)
    T.deepEq(c.env.UISpecialFrames, { WINDOW })
    window(c):Hide()
    c.codex.Toggle()
    T.eq(window(c):IsShown(), true, "at the first click after that")
    window(c).CloseButton:GetScript("OnClick")(window(c).CloseButton)
    T.eq(window(c):IsShown(), false)
  end)
end)

T.describe("The count", function()
  T.it("is of the species caught, old captures included, beside every page", function()
    local c = client()
    c.codex.Show()
    T.eq(count(c), "Species 0/27")
    catch(c, SMALLFISH, { live = false })
    catch(c, SMALLFISH)
    catch(c, MACKEREL)
    catch(c, 990001)
    choose(c, "Mulgore")
    T.eq(count(c), "Species 2/27")
  end)

  T.it("leaves the seasonal fish out", function()
    local c = client()
    catch(c, MACKEREL)
    catch(c, SQUID)
    c.codex.Show()
    T.eq(count(c), "Species 1/27")
    T.eq(names(c)[28], "Raw Winter Squid", "and yet shows it")
  end)
end)

T.describe("The list", function()
  T.it("has the seven starter pages under their head, each with its stars, and then all species", function()
    local c = client()
    catch(c, SMALLFISH, { grade = HEFTY })
    catch(c, SMALLFISH, { map = 1426 })
    c.codex.Show()
    T.deepEq(list(c), { "Starter waters", "Elwynn Forest **-", "Dun Morogh *--", "Tirisfal Glades ---", "Mulgore ---",
      "Durotar ---", "Teldrassil ---", "Zephras Isle ---", "> All species" })
  end)

  T.it("calls a zone as the client does, on its page and for the fish it misses too", function()
    local c = client({ zones = { [ELWYNN] = "Wald von Elwynn", [1426] = "" } })
    c.codex.Show()
    T.deepEq({ list(c)[2], list(c)[3] }, { "Wald von Elwynn ---", "Dun Morogh ---" })
    choose(c, "Wald von Elwynn")
    T.eq(says(c)[1], "Wald von Elwynn")
    T.eq(says(c)[4], "Next missing: Raw Brilliant Smallfish, Wald von Elwynn")
  end)

  T.it("takes a click as Blizzard's lists do, with their sound, behind the one mute", function()
    local c = client()
    c.codex.Show()
    choose(c, "Mulgore")
    T.deepEq(c.sounds, { 839, 1115 })
    T.deepEq(c.presence, { "click" })
    c.db.settings.sound = false
    choose(c, "All species")
    T.deepEq(c.sounds, { 839, 1115 })
    T.eq(#c.presence, 2)
    T.eq(says(c)[1], "All species")
  end)
end)

T.describe("Opening", function()
  T.it("shows the page of the zone the player is in", function()
    local c = client({ map = ELWYNN })
    c.codex.Show()
    T.eq(says(c)[1], "Elwynn Forest")
    T.eq(list(c)[2], "> Elwynn Forest ---")
    choose(c, "Mulgore")
    c.codex.Show()
    T.eq(says(c)[1], "Mulgore", "an open one stays where it is")
    c.codex.Hide()
    c.ctl.zone.map = 2665
    c.codex.Toggle()
    T.eq(says(c)[1], "Zephras Isle", "by either of its two maps")
  end)

  T.it("shows all species where no page is, or where the client does not say", function()
    local c = client({ map = DUROTAR })
    local function opens()
      c.codex.Hide()
      c.codex.Show()
      return says(c)[1]
    end
    T.eq(opens(), "Durotar")
    c.ctl.zone.map = 1427 -- Searing Gorge
    T.eq(opens(), "All species")
    c.ctl.zone.map = nil
    T.eq(opens(), "All species")
    c.ctl.zone.map = DUROTAR
    c.ctl.api("issecretvalue", function(v) return v == DUROTAR end)
    T.eq(opens(), "All species")
  end)
end)

T.describe("A page", function()
  T.it("nothing was caught on: its name, three empty stars, what the first one pays, a fish still to find, and which", function()
    local c = client()
    c.codex.Show()
    choose(c, "Elwynn Forest")
    T.deepEq(says(c), { "Elwynn Forest", "---", "1 star: 25 Glimmer, 40 XP", "Next missing: Raw Brilliant Smallfish, Elwynn Forest" })
    T.deepEq(names(c), { "?" })
  end)

  T.it("at one star names its fish and what the second one pays, and misses nothing", function()
    local c = client()
    catch(c, SMALLFISH)
    c.codex.Show()
    choose(c, "Elwynn Forest")
    T.deepEq(says(c), { "Elwynn Forest", "*--", "2 stars: 50 Glimmer, 80 XP" })
    T.deepEq(names(c), { "Raw Brilliant Smallfish" })
  end)

  -- The third star is a Legend's, which arrives with R7: nothing on the page promises what it pays.
  T.it("at two stars has no reward left to name", function()
    local c = client()
    catch(c, SMALLFISH, { grade = HEFTY })
    c.codex.Show()
    choose(c, "Elwynn Forest")
    T.deepEq(says(c), { "Elwynn Forest", "**-" })
    c.db.codex.pages.elwynn.stars = 3 -- a later addon's, which ns.Codex.repair keeps
    choose(c, "Elwynn Forest")
    T.deepEq(says(c), { "Elwynn Forest", "***" })
  end)

  T.it("shows the fish its stars ask for first, and then those that also live there", function()
    local c = client()
    catch(c, SMALLFISH)
    c.codex.Show()
    choose(c, "Durotar")
    T.deepEq(names(c), { "?", "Raw Brilliant Smallfish" })
    T.deepEq(says(c), { "Durotar", "---", "1 star: 25 Glimmer, 40 XP", "Next missing: Raw Slitherskin Mackerel, Durotar" })
  end)

  -- No starter page asks for two species, but pages of a later rung will.
  T.it("that asks for two species has no star for one of them, and names the other", function()
    local c = client()
    c.ns.Pages.byID.elwynn.required = { MACKEREL, SMALLFISH }
    catch(c, MACKEREL)
    c.codex.Show()
    choose(c, "Elwynn Forest")
    T.deepEq(names(c), { "Raw Slitherskin Mackerel", "?" })
    T.deepEq(says(c), { "Elwynn Forest", "---", "1 star: 25 Glimmer, 40 XP", "Next missing: Raw Brilliant Smallfish, Elwynn Forest" })
  end)

  -- K70: history fills the counts, and only a live catch earns a star.
  T.it("shows a fish from the old captures as caught, with its star still to earn", function()
    local c = client()
    catch(c, SMALLFISH, { live = false })
    c.codex.Show()
    choose(c, "Elwynn Forest")
    T.deepEq(names(c), { "Raw Brilliant Smallfish" })
    T.deepEq(says(c), { "Elwynn Forest", "---", "1 star: 25 Glimmer, 40 XP", "Next missing: Raw Brilliant Smallfish, Elwynn Forest" })
  end)

  -- A star is of one page, and the fish are the whole account's.
  T.it("shows a fish caught elsewhere, and still misses it here", function()
    local c = client()
    catch(c, SMALLFISH, { map = 1426 })
    c.codex.Show()
    choose(c, "Elwynn Forest")
    T.deepEq(names(c), { "Raw Brilliant Smallfish" })
    T.deepEq(says(c), { "Elwynn Forest", "---", "1 star: 25 Glimmer, 40 XP", "Next missing: Raw Brilliant Smallfish, Elwynn Forest" })
  end)

  T.it("does not show a fish that nobody knows, and is none the worse for it", function()
    local c = client()
    catch(c, 990001, { grade = HEFTY })
    c.codex.Show()
    choose(c, "Elwynn Forest")
    T.deepEq(names(c), { "?" })
    T.deepEq(says(c), { "Elwynn Forest", "---", "1 star: 25 Glimmer, 40 XP", "Next missing: Raw Brilliant Smallfish, Elwynn Forest" })
  end)

  T.it("leaves nothing of the page before it", function()
    local c = client()
    catch(c, SMALLFISH, { grade = HEFTY })
    c.codex.Show()
    choose(c, "Durotar")
    choose(c, "Elwynn Forest")
    T.deepEq(names(c), { "Raw Brilliant Smallfish" })
    T.deepEq(says(c), { "Elwynn Forest", "**-" })
    T.deepEq({ list(c)[2], list(c)[6] }, { "> Elwynn Forest **-", "Durotar ---" })
    choose(c, "Durotar")
    T.deepEq(names(c), { "?", "Raw Brilliant Smallfish" }, "and the first one comes back whole")
  end)
end)

-- Every species of the Codex by ascending ID, seasonal fish apart (docs/research/forever-fishing.md:180-204, 225).
local SPECIES = { { 4603, "Raw Spotted Yellowtail" }, { 6289, "Raw Longjaw Mud Snapper" }, { 6291, "Raw Brilliant Smallfish" },
  { 6303, "Raw Slitherskin Mackerel" }, { 6308, "Raw Bristle Whisker Catfish" }, { 6317, "Raw Loch Frenzy" }, { 6358, "Oily Blackmouth" },
  { 6359, "Firefin Snapper" }, { 6361, "Raw Rainbow Fin Albacore" }, { 6362, "Raw Rockscale Cod" }, { 6458, "Oil Covered Fish" },
  { 6522, "Deviate Fish" }, { 8365, "Raw Mithril Head Trout" }, { 8959, "Raw Spinefin Halibut" }, { 13422, "Stonescale Eel" },
  { 13754, "Raw Glossy Mightfish" }, { 13757, "Lightning Eel" }, { 13758, "Raw Redgill" }, { 13759, "Raw Nightfin Snapper" },
  { 13760, "Raw Sunscale Salmon" }, { 13888, "Darkclaw Lobster" }, { 13889, "Raw Whitescale Salmon" }, { 13890, "Raw Plated Armorfish" },
  { 13893, "Large Raw Mightfish" }, { 21071, "Raw Sagefish" }, { 21153, "Raw Greater Sagefish" }, { 251524, "Whimsyfin" } }
local SEASONAL = { { SQUID, "Raw Winter Squid" }, { BASS, "Raw Summer Bass" } }

T.describe("All species", function()
  T.it("shows the 27 by their ID, and the two seasonal fish under a head of their own", function()
    local c = client()
    c.codex.Show()
    T.deepEq(says(c), { "All species", "Seasons: returns every year" })
    T.eq(table.concat(names(c)), ("?"):rep(29))
    local want = {}
    for _, group in ipairs({ SPECIES, SEASONAL }) do
      for _, fish in ipairs(group) do
        catch(c, fish[1])
        want[#want + 1] = fish[2]
      end
    end
    choose(c, "All species")
    T.deepEq(names(c), want)
    for i, fish in ipairs(cells(c)) do
      T.eq(fish.top < topOf(c, "Seasons: returns every year"), i > 27, fish.words .. " and the head of the seasons")
    end
  end)

  T.it("does not show a fish that nobody knows", function()
    local c = client()
    catch(c, 990001)
    c.codex.Show()
    T.eq(table.concat(names(c)), ("?"):rep(29))
  end)
end)

T.describe("A fish in the grid (ui-style.md row 10)", function()
  -- What can be seen of a cell: each picture with its size, how far above the middle it is, its strength, and its corners when it has
  -- others than its own; and then the shadow and the colour of the name.
  local function look(c, fish)
    local seen = {}
    local _, right, bottom = lies(fish.cell)
    for _, t in ipairs(c.textures) do
      if t:GetParent() == fish.cell and wears(t) then
        local l, r, b, top = lies(t)
        T.eq((l + r) / 2, right - 25, "in the middle")
        seen[#seen + 1] = ("%s %dx%d up %d %.2f%s %s"):format(wears(t), r - l, top - b, (top + b) / 2 - bottom - 25, t:GetAlpha() or 1,
          last(t, "SetDesaturated") and " grey" or "", table.concat({ last(t, "SetTexCoord") }, " "))
      end
    end
    seen[#seen + 1] = "shadow " .. table.concat({ last(fish.name, "SetShadowColor") }, " ")
    seen[#seen + 1] = fish.words .. " in " .. table.concat({ last(fish.name, "SetTextColor") }, " ")
    return seen
  end
  local CAUGHT_LOOK = { "133894 42x42 up 1 1.00 0.04347826 0.95652173 0.04347826 0.95652173",
    "collections-itemborder-collected 56x56 up 0 1.00 ", "shadow 0 0 0 1", "Raw Brilliant Smallfish in 1 0.82 0" }
  local MISSING_LOOK = { "133894 42x41 up 2 0.18 grey 0.063 0.938 0.063 0.917", "collections-itemborder-uncollected 50x50 up 2 1.00 ",
    "collections-itemborder-uncollected-innerglow 42x41 up 2 0.18 ", "shadow 0 0 0 0.33", "? in 0.33 0.27 0.2" }

  T.it("stands in the collected frame with its name in gold, or as a silhouette without a name", function()
    local c = client({ map = ELWYNN })
    c.codex.Show()
    T.deepEq(look(c, cells(c)[1]), MISSING_LOOK)
    catch(c, SMALLFISH)
    c.ns.bus:Emit("LIVING_CHANGED")
    T.deepEq(look(c, cells(c)[1]), CAUGHT_LOOK)
  end)

  T.it("is the TOC's fish where the client lacks its picture, caught or not", function()
    local c = client({ map = ELWYNN })
    c.ctl.api("C_Texture.GetFilenameFromFileDataID", function(file) if file ~= 133894 then return "Interface/File.blp" end end)
    c.codex.Show()
    T.eq(look(c, cells(c)[1])[1]:match("^%S+"), "133888")
    catch(c, SMALLFISH)
    c.ns.bus:Emit("LIVING_CHANGED")
    T.eq(look(c, cells(c)[1])[1]:match("^%S+"), "133888")
    choose(c, "Durotar")
    T.eq(look(c, cells(c)[1])[1]:match("^%S+"), "133910", "the Mackerel has its own")
  end)

  T.it("takes nothing over from the one that stood there before", function()
    local c = client()
    catch(c, SMALLFISH)
    c.codex.Show()
    choose(c, "Elwynn Forest")
    choose(c, "Durotar")
    T.eq(look(c, cells(c)[1])[5], "? in 0.33 0.27 0.2")
    T.deepEq(look(c, cells(c)[2]), CAUGHT_LOOK)
  end)

  T.it("tells all that is known of it, its Tide's Favor last", function()
    local c = client({ map = ELWYNN })
    catch(c, SMALLFISH, { grade = 1, w = 30 })
    catch(c, SMALLFISH, { grade = HEFTY, w = 124, sheen = "Gleam", map = DUROTAR, ts = CAUGHT + 86400 })
    catch(c, SMALLFISH, { grade = SOUND, w = 90, sheen = "Opaline" })
    catch(c, MACKEREL, { grade = 1, w = 1, sheen = "Ghost" })
    c.db.pity["prize:6291"], c.db.pity["prize:6303"] = 12 * 8, 5 * 8
    c.codex.Show()
    T.deepEq(tip(c, cells(c)[1].cell), { "title: Raw Brilliant Smallfish", "normal: Caught so far: 3",
      "normal: Best weight: 1.24 lb (rolled)", "normal: Best grade: Hefty", "normal: Grades seen: Runt, Sound, Hefty",
      "normal: Sheens seen: Opaline, Gleam", "normal: First caught in Elwynn Forest, 11/14/26",
      "normal: Tide's Favor", "white: Prize or better within 18 more fish", "bar: 12 of 30" })
    choose(c, "Durotar")
    T.deepEq(tip(c, cells(c)[1].cell), { "title: Raw Slitherskin Mackerel", "normal: Caught so far: 1",
      "normal: Best weight: 0.01 lb (rolled)", "normal: Best grade: Runt", "normal: Grades seen: Runt", "normal: Sheens seen: Ghost",
      "normal: First caught in Elwynn Forest, 11/14/26", "normal: Tide's Favor", "white: Prize or better within 25 more fish",
      "bar: 5 of 30" })
  end)

  T.it("that nobody caught yet says no more than that", function()
    local c = client({ map = ELWYNN })
    c.db.pity["prize:6291"] = 12 * 8
    c.codex.Show()
    T.deepEq(tip(c, cells(c)[1].cell), { "title: ?", "normal: Not caught yet" })
  end)

  -- What was not rolled has no weight, grade or sheen, and a star asks for a live catch (K70).
  local NONE_SINCE = "Caught so far: 2, none on record since the Living Barrel"
  T.it("from the old captures says so, and nothing that is not known", function()
    local c = client({ map = ELWYNN })
    catch(c, SMALLFISH, { live = false })
    catch(c, SMALLFISH, { live = false })
    c.codex.Show()
    T.deepEq(tip(c, cells(c)[1].cell), { "title: Raw Brilliant Smallfish", "normal: " .. NONE_SINCE,
      "normal: First caught in Elwynn Forest, 11/14/26", "normal: Tide's Favor", "white: Prize or better within 30 more fish",
      "bar: 0 of 30" })
    catch(c, SMALLFISH)
    T.eq(tip(c, cells(c)[1].cell)[2], "normal: " .. NONE_SINCE, "until it is drawn again")
    c.ns.bus:Emit("LIVING_CHANGED")
    T.eq(told(c)[2], "normal: Caught so far: 3", "and then at once, under the mouse")
  end)

  -- A record whose live catches were lost is repaired to one catch, none of them live (ns.Codex.repair). It may well have been live, so
  -- nothing may say that it was not.
  T.it("whose record was damaged says no more than is still known", function()
    local c = client({ map = ELWYNN })
    catch(c, SMALLFISH, { map = 1 }) -- on no page, so none remembers it
    c.db.codex.species[SMALLFISH] = "damaged"
    c.ns.Codex.repair(c.db.codex)
    c.codex.Show()
    T.eq(tip(c, cells(c)[1].cell)[2], "normal: Caught so far: 1, none on record since the Living Barrel")
  end)

  T.it("tells where and when as far as it knows them", function()
    for _, case in ipairs({ { { map = 1427 }, "First caught on 11/14/26" }, { { ts = 0 }, "First caught in Elwynn Forest" },
      { { map = 1426, ts = 0 }, "First caught in Dun Morogh" }, { { map = 0, ts = 0 }, nil } }) do
      local c = client()
      catch(c, SMALLFISH, case[1])
      c.codex.Show()
      T.eq(tip(c, cells(c)[3].cell)[6], case[2] and "normal: " .. case[2] or "normal: Tide's Favor")
    end
  end)

  T.it("counts its Tide's Favor down to the catch that is certain", function()
    local c = client({ map = ELWYNN })
    catch(c, SMALLFISH)
    c.codex.Show()
    for misses, words in pairs({ [0] = "30 more fish", [18] = "12 more fish", [29] = "1 more fish" }) do
      c.db.pity["prize:6291"] = misses * 8
      local lines = tip(c, cells(c)[1].cell)
      T.eq(lines[#lines - 1], "white: Prize or better within " .. words)
      T.eq(lines[#lines], ("bar: %d of 30"):format(misses))
    end
  end)

  T.it("keeps its Tide's Favor off the page itself", function()
    local c = client({ map = ELWYNN })
    catch(c, SMALLFISH)
    c.codex.Show()
    for _, name in ipairs({ "Elwynn Forest", "All species" }) do
      choose(c, name)
      for _, text in ipairs(texts(c)) do T.falsy(text.words:find("Favor") or text.words:find("within"), text.words) end
    end
  end)
end)

T.describe("The stars in words (ui-style.md section 6)", function()
  local function words(fish)
    return "normal: 1 star: Charted", "normal: 2 stars: Surveyed, " .. fish .. " at Hefty or better",
      "normal: 3 stars: its Legend, arrives with R7"
  end
  T.it("stand in the tooltip of the page's stars, and of each page in the list", function()
    local c = client({ map = ELWYNN })
    catch(c, SMALLFISH)
    c.codex.Show()
    local stars
    for _, frame in ipairs(c.frames) do
      if rawget(frame, "__template") == "TalentFrameStarGridTemplate" and frame:GetParent():GetObjectType() == "Frame" then stars = frame end
    end
    T.deepEq(tip(c, stars), { "title: 1 of 3 stars", words("Raw Brilliant Smallfish") })
    T.deepEq(tip(c, button(c, "Elwynn Forest")), { "title: 1 of 3 stars", words("Raw Brilliant Smallfish") })
    -- The Smallfish lives there too, but no star of that page asks for it (gdd.md:464).
    T.deepEq(tip(c, button(c, "Durotar")), { "title: 0 of 3 stars", words("Raw Slitherskin Mackerel") })
    catch(c, SMALLFISH, { grade = HEFTY })
    c.ns.bus:Emit("LIVING_CHANGED")
    T.deepEq(tip(c, stars), { "title: 2 of 3 stars", words("Raw Brilliant Smallfish") })
    choose(c, "Teldrassil")
    T.deepEq(tip(c, stars), { "title: 0 of 3 stars", words("Raw Slitherskin Mackerel") }, "of the page in view")
    c.ns.Pages.byID.teldrassil.required = { MACKEREL, SMALLFISH } -- as pages of a later rung will
    c.ns.bus:Emit("LIVING_CHANGED")
    T.deepEq(tip(c, stars), { "title: 0 of 3 stars", words("Raw Slitherskin Mackerel and Raw Brilliant Smallfish") })
    T.eq(button(c, "All species"):GetScript("OnEnter"), nil)
  end)

  T.it("name no fish on a page that asks for none any more", function()
    local c = client({ map = 2521 }) -- Zephras Isle asks for the Smallfish alone
    for _ = 1, 150 do catch(c, MACKEREL, { map = 2521 }) end
    c.codex.Show()
    T.deepEq(tip(c, button(c, "Zephras Isle")), { "title: 1 of 3 stars", words("any fish but a seasonal one") })
  end)
end)

T.describe("While it is open", function()
  T.it("follows every catch, and stays on its page", function()
    local c = client({ map = ELWYNN })
    c.codex.Show()
    c.ns.bus:Emit("CATCH_CONFIRMED", { itemID = SMALLFISH, qty = 1, name = "Raw fish", quality = 1, mapID = ELWYNN })
    T.deepEq(names(c), { "Raw Brilliant Smallfish" })
    T.eq(list(c)[2]:sub(1, 17), "> Elwynn Forest *")
    T.eq(count(c), "Species 1/27")
    T.deepEq(c.sounds, { 839 })
  end)

  T.it("alone: closed or never opened, it asks for nothing", function()
    local c = client()
    local asked = 0
    for _, name in ipairs({ "CodexPage", "CodexSpecies", "CodexSummary" }) do
      local ask = c.ns.Living[name]
      c.ns.Living[name] = function(...)
        asked = asked + 1
        return ask(...)
      end
    end
    c.ns.bus:Emit("LIVING_CHANGED")
    T.eq(window(c), nil)
    c.codex.Show()
    T.truthy(asked > 0)
    c.codex.Hide()
    asked = 0
    c.ns.bus:Emit("LIVING_CHANGED")
    T.eq(asked, 0)
  end)
end)

T.describe("The save", function()
  -- ns.db is that addon's then, and the game plays on its own beside it (docs/design/living-barrel.md section 4).
  T.it("of a newer addon is left alone: the Codex is of this session's own catches", function()
    local c = client({ map = ELWYNN, future = true })
    c.codex.Show()
    T.eq(count(c), "Species 0/27")
    c.ns.bus:Emit("CATCH_CONFIRMED", { itemID = SMALLFISH, qty = 1, name = "Raw fish", quality = 1, mapID = ELWYNN })
    T.eq(count(c), "Species 1/27")
    T.deepEq(names(c), { "Raw Brilliant Smallfish" })
    choose(c, "All species")
    T.eq(names(c)[3], "Raw Brilliant Smallfish")
    T.deepEq(c.db, { schema = 99, codex = "a later addon's", settings = { sound = true } })
  end)

  T.it("is never written by looking: at every page, every fish and every star", function()
    local c = client({ map = ELWYNN })
    catch(c, SMALLFISH)
    catch(c, SQUID, { live = false })
    local before = c.ns.Util.deepCopy(c.db)
    c.codex.Show()
    for _, text in ipairs(texts(c)) do
      local b = text.string:GetParent()
      if b:GetObjectType() == "Button" then
        b:GetScript("OnClick")(b, "LeftButton", false)
        for _, frame in ipairs(c.frames) do if frame:IsVisible() and frame:GetScript("OnEnter") then tip(c, frame) end end
      end
    end
    c.ns.bus:Emit("LIVING_CHANGED")
    c.codex.Hide()
    T.deepEq(c.db, before)
  end)
end)

T.describe("What it is made of (ui-style.md rows 9, 10 and 23)", function()
  local function find(c, template)
    for _, frame in ipairs(c.frames) do if rawget(frame, "__template") == template and frame:IsVisible() then return frame end end
  end
  local function art(c, name)
    for _, t in ipairs(c.textures) do if wears(t) == name then return t end end
  end

  -- Row 9. The stub answers nothing about a button's highlight, so what it was given is read.
  T.it("draws the list with the art of Blizzard's collections, on an inset beside the page", function()
    local c = client({ map = ELWYNN })
    c.codex.Show()
    local inset = { lies(find(c, "InsetFrameTemplate")) }
    T.deepEq(inset, { 4, 225, -601, -60 })
    local y = inset[4]
    for _, name in ipairs({ "Elwynn Forest", "Dun Morogh", "Tirisfal Glades", "Mulgore", "Durotar", "Teldrassil", "Zephras Isle", "All species" }) do
      local b = button(c, name)
      local place, grounds = { lies(b) }, {}
      for _, t in ipairs(c.textures) do
        if t:GetParent() == b and wears(t) then
          grounds[#grounds + 1] = wears(t)
          T.deepEq({ lies(t) }, place, wears(t))
        end
      end
      T.deepEq(grounds, { "PetList-ButtonBackground", name == "Elwynn Forest" and "PetList-ButtonSelect" or nil })
      T.eq(last(b, "SetHighlightAtlas"), "PetList-ButtonHighlight")
      T.truthy(place[1] >= inset[1] and place[2] <= inset[2] and place[3] >= inset[3] and place[4] <= y, name .. " under the one before it")
      y = place[3]
    end
  end)

  T.it("lays the right side on the ground of Blizzard's collections, and a page's head on the fishing card", function()
    local c = client({ map = ELWYNN })
    c.codex.Show()
    T.deepEq({ lies(find(c, "CollectionsBackgroundTemplate")) }, { 228, 914, -601, -60 })
    local card = art(c, "Profession-overview-card-generic-Fishing")
    local left, right, bottom, top = lies(card)
    T.deepEq({ right - left, top - bottom }, { 225, 275 })
    local on = {}
    for _, text in ipairs(texts(c)) do
      if text.left >= left and text.left < right and text.top <= top and text.top > bottom then on[#on + 1] = text.words end
    end
    T.deepEq(on, { "Elwynn Forest", "1 star: 25 Glimmer, 40 XP" })
    for _, text in ipairs(texts(c)) do
      if text.left >= left and text.left < right and text.top <= top and text.top > bottom then
        local l, r = lies(text.string)
        T.eq((l + r) / 2, (left + right) / 2, text.words .. " in the middle of the card")
      end
    end
    choose(c, "All species")
    T.eq(art(c, "Profession-overview-card-generic-Fishing"), nil)
  end)

  T.it("uses Blizzard's font objects", function()
    local c, fonts = client({ map = ELWYNN }), {}
    c.codex.Show()
    for _, name in ipairs({ "Elwynn Forest", "All species" }) do
      choose(c, name)
      for _, text in ipairs(texts(c)) do
        local where = text.string:GetParent():GetObjectType() == "Button" and "list: " or ""
        fonts[where .. text.words] = text.string.__font
      end
    end
    for _, page in ipairs(c.ns.Pages.list) do
      T.eq(fonts["list: " .. page.name], "FriendsFont_Normal")
      fonts["list: " .. page.name] = nil
    end
    T.deepEq(fonts, { ["list: All species"] = "FriendsFont_Normal", ["Starter waters"] = "GameFontNormal", Species = "GameFontNormalSmall",
      ["0/27"] = "GameFontHighlightSmall", ["Elwynn Forest"] = "GameFontNormalLarge", ["1 star: 25 Glimmer, 40 XP"] = "GameFontHighlight",
      ["?"] = "GameFontNormal", ["Next missing: Raw Brilliant Smallfish, Elwynn Forest"] = "GameFontNormal",
      ["All species"] = "GameFontNormalLarge", ["Seasons: returns every year"] = "GameFontNormal" })
  end)

  T.it("has room for all it says: each piece on its own ground, and none on another", function()
    local c = client({ map = ELWYNN, zones = { [DUROTAR] = ("Durotar"):rep(9) } })
    for _, group in ipairs({ SPECIES, SEASONAL }) do for _, fish in ipairs(group) do catch(c, fish[1], { map = 1 }) end end
    c.ctl.items[SMALLFISH] = { info = { ("Smallfish "):rep(9), nil, 1 } } -- a long name in the client's language
    c.codex.Show()
    T.truthy(window(c):GetWidth() <= 1024 and window(c):GetHeight() <= 768, "it fits the smallest screen of the client")
    for _, name in ipairs({ ("Durotar"):rep(9), "Teldrassil", "All species" }) do
      choose(c, name)
      local pieces = {}
      local function piece(what, region, l, r, b, t)
        local mine = { lies(region) }
        for _, other in ipairs(pieces) do
          T.truthy(mine[2] <= other[1] or mine[1] >= other[2] or mine[4] <= other[3] or mine[3] >= other[4], what .. " lies on " .. other.what)
        end
        T.truthy(mine[1] >= l and mine[2] <= r and mine[3] >= b and mine[4] <= t, what .. " leaves its ground")
        mine.what = what
        pieces[#pieces + 1] = mine
      end
      for _, text in ipairs(texts(c)) do
        local parent = text.string:GetParent()
        if parent:GetObjectType() == "Button" or parent:GetWidth() == 130 then piece(text.words, text.string, lies(parent))
        elseif text.left < 225 then piece(text.words, text.string, 4, 225, -601, -60)
        else piece(text.words, text.string, 228 + 8, 914 - 8, -601 + 8, -60 - 8) end
        T.truthy(select(2, sizeOf(text.string)) <= 36, text.words .. " in three lines")
        local words = text.string:GetText()
        T.truthy(name ~= "Teldrassil" or words:find("Durotar") or text.string:GetWidth() == 0 or #words * LETTER[text.string.__font][1]
          <= text.string:GetWidth() or select(2, sizeOf(text.string)) > LETTER[text.string.__font][2], words .. " is not cut off")
        T.eq(last(text.string, "SetJustifyH"), text.string:GetWidth() > 0 and text.string.__font ~= "GameFontNormalLarge" and "LEFT" or nil,
          text.words .. ": the client centres what has a width")
      end
      for i, fish in ipairs(cells(c)) do piece("fish " .. i, fish.cell, 228 + 8, 914 - 8, -601 + 8, -60 - 8) end
      for _, frame in ipairs(c.frames) do
        if rawget(frame, "__template") == "TalentFrameStarGridTemplate" and frame:IsVisible() then piece("stars", frame, lies(frame:GetParent())) end
      end
    end
  end)

  -- Fallbacks are older art of Blizzard's, never ours (ui-style.md Rule 7).
  T.it("still shows the stars on a client without their template or their pictures, and in the same places", function()
    local function places(c)
      local all = {}
      for _, t in ipairs(c.textures) do
        if starOf(t) then all[#all + 1] = table.concat({ lies(t) }, " ") end
      end
      table.sort(all)
      return all
    end
    local usual = client({ map = ELWYNN })
    usual.codex.Show()
    T.eq(#places(usual), 24)
    for _, lacks in ipairs({ "TalentFrameStarGridTemplate", "auctionhouse-icon-favorite", "auctionhouse-icon-favorite-off" }) do
      local c = client({ map = ELWYNN, lacks = { lacks } })
      catch(c, SMALLFISH)
      c.codex.Show()
      T.eq(list(c)[2], "> Elwynn Forest *--", lacks)
      T.eq(says(c)[2], "*--", lacks)
      T.eq(art(c, "auctionhouse-icon-favorite") ~= nil, lacks == "TalentFrameStarGridTemplate", lacks)
      catch(c, SMALLFISH, { grade = HEFTY })
      c.ns.bus:Emit("LIVING_CHANGED")
      T.eq(says(c)[2], "**-", lacks)
      T.deepEq(places(c), places(usual), lacks)
    end
  end)

  T.it("frames the caught and the missing from one set: the older one when the client lacks either", function()
    for _, lacks in ipairs({ "collections-itemborder-collected", "collections-itemborder-uncollected" }) do
      local c = client({ map = DUROTAR, lacks = { lacks } })
      catch(c, SMALLFISH)
      c.codex.Show()
      T.truthy(art(c, "Interface\\Buttons\\UI-Quickslot2") and art(c, "Interface\\Common\\WhiteIconFrame"), lacks)
      T.eq(art(c, "collections-itemborder-collected") or art(c, "collections-itemborder-uncollected"), nil)
    end
  end)

  T.it("still shows and tells everything on a client without the collections art, or any of the newer frames", function()
    local all = { "CollectionsBackgroundTemplate", "InsetFrameTemplate", "InsetFrameTemplate3", "TalentFrameStarGridTemplate",
      "collections-itemborder-collected", "collections-itemborder-uncollected", "collections-itemborder-uncollected-innerglow",
      "PetList-ButtonBackground", "PetList-ButtonHighlight", "PetList-ButtonSelect", "Profession-overview-card-generic-Fishing" }
    for _, silent in ipairs({ false, true }) do
      local c = client({ map = DUROTAR, lacks = all, silent = silent })
      catch(c, SMALLFISH)
      c.codex.Show()
      for _, name in ipairs(all) do T.eq(art(c, name), nil, name) end
      T.deepEq(names(c), { "?", "Raw Brilliant Smallfish" })
      T.deepEq(says(c), { "Durotar", "---", "1 star: 25 Glimmer, 40 XP", "Next missing: Raw Slitherskin Mackerel, Durotar" })
      T.eq(#list(c), 9)
      local looks = {}
      for i, fish in ipairs(cells(c)) do
        looks[i] = {}
        for _, t in ipairs(c.textures) do
          if t:GetParent() == fish.cell and wears(t) then
            looks[i][#looks[i] + 1] = ("%s %dx%d %s"):format(wears(t), t:GetWidth(), t:GetHeight(), table.concat({ last(t, "SetVertexColor") }, " "))
          end
        end
      end
      T.deepEq(looks, { { "133910 42x41 ", "Interface\\Buttons\\UI-Quickslot2 73x73 " },
        { "133894 42x42 ", "Interface\\Common\\WhiteIconFrame 42x42 1 0.82 0" } })
      local marble, whole = "Interface\\FrameGeneral\\UI-Background-Marble", false
      for _, t in ipairs(c.textures) do whole = whole or wears(t) == marble and table.concat({ lies(t) }, " ") == "228 914 -601 -60" end
      T.eq(whole, true, "marble under the whole page")
      local b, light = button(c, "Durotar"), "Interface\\QUESTFRAME\\UI-QuestLogTitleHighlight"
      T.eq(art(c, light):GetParent(), b)
      T.eq(last(art(c, light), "SetBlendMode"), "ADD")
      T.deepEq({ last(b, "SetHighlightTexture") }, { light, "ADD" })
      choose(c, "All species")
      T.eq(#names(c), 29)
    end
  end)
end)

T.describe("A login", function()
  -- The whole addon: the first catch, and the Codex on the page of the zone it was made in.
  T.it("the Codex shows the first catch, on the page of its zone", function()
    local env, ctl = W.new()
    ctl.serverTime, ctl.zone.map = NOW, ELWYNN
    ctl.api("IsInInstance", function() return false, "none" end)
    ctl.api("C_XMLUtil.GetTemplateInfo", function() return {} end)
    local c, create = { env = env, strings = {} }, env.CreateFrame
    env.CreateFrame = function(...)
      local frame = create(...)
      local make = frame.CreateFontString
      rawset(frame, "CreateFontString", function(...)
        c.strings[#c.strings + 1] = make(...)
        return c.strings[#c.strings]
      end)
      return frame
    end
    local ns = W.boot(env)
    ns.TankWindow:Show()
    ns.bus:Emit("CATCH_CONFIRMED", { itemID = SMALLFISH, qty = 1, name = "Raw fish", quality = 1, mapID = ELWYNN })
    ns.CodexWindow.Toggle()
    local seen = {}
    for _, s in ipairs(c.strings) do if s:IsVisible() then seen[rawget(s, "__text") or ""] = true end end
    T.truthy(seen["1/27"] and seen["Elwynn Forest"] and seen["Raw Brilliant Smallfish"] and not seen["?"])
    T.deepEq(ctl.errors, {})
  end)
end)
