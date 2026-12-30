-- UI/Popups, UI/CatchToast and UI/LevelBanner: the toast for a notable catch, the level-up banner, and the one polite queue
-- behind both (docs/design/brief.md#decided-level-progression-2026-12-01; docs/design/ui-style.md rows 18 and 20 and
-- section 5; docs/design/keepers-path.md section 5.2). Driven as the game drives them: by the bus events of
-- docs/design/living-barrel.md section 5 with results made by hand, by the client's own frames and answers, by frames
-- drawn and by the mouse. Stub-verified only: how it looks is for ui-style.md section 9's probe 12.
local T = ...
local W = dofile("tests/stubs/wow_env.lua")

-- What the popups use of the addon, in the TOC's order. The whole addon takes 30 ms to load, and each test wants a client
-- of its own; "A login" at the end runs the whole.
local FILES = {}
for _, path in ipairs({ "Core/Init.lua", "Core/EventBus.lua", "Sim/Rolls.lua", "Sim/Resident.lua", "Data/Constants.lua",
  "Data/KeeperPath.lua", "Adapters/WoWEnv.lua", "UI/Kit.lua", "UI/Popups.lua", "UI/CatchToast.lua", "UI/LevelBanner.lua" }) do
  FILES[#FILES + 1] = assert(loadfile("AzerothAquarium/" .. path))
end

-- A logged-in client, out of combat and outside instances. opts:
--   settings   the saved settings (sound and popups on when left out)
--   lacks      names of atlases that the client says it does not have
-- c.world is what the client answers, which a test changes as it likes: combat, inside (an instance), restricted (a type of
-- addon restriction, 0 to 5), watching (the Watch view), lineOut (a fishing line is out) and tops (the heights at which the
-- fishing row's upper edge is and will be: UI/LineRow.lua). The screen is 1365 x 768. c.sounds, c.presence and c.opened list the sounds played, the
-- presence told to ns.Away, and the windows asked for; c.looks counts how often the client was asked about combat.
local function client(opts)
  opts = opts or {}
  local env, ctl = W.new()
  local lacks = {}
  for _, name in ipairs(opts.lacks or {}) do lacks[name] = true end
  local c = { env = env, ctl = ctl, sounds = {}, presence = {}, opened = {}, frames = {}, fonts = {}, layers = {}, looks = 0,
    world = { combat = false, inside = false, watching = false } }
  ctl.api("PlaySound", function(kit) c.sounds[#c.sounds + 1] = kit end)
  ctl.api("InCombatLockdown", function()
    c.looks = c.looks + 1
    return c.world.combat
  end)
  ctl.api("IsInInstance", function() return c.world.inside, c.world.inside and "party" or "none" end)
  ctl.api("C_RestrictedActions.GetAddOnRestrictionState", function(kind) return kind == c.world.restricted and 2 or 0 end)
  ctl.api("C_Texture.GetAtlasInfo", function(name) if not lacks[name] then return {} end end)
  env.UIParent:SetSize(1365, 768)
  local create = env.CreateFrame
  env.CreateFrame = function(...)
    local frame = create(...)
    c.frames[#c.frames + 1] = frame
    frame.__strings, frame.__textures = {}, {}
    local makeString, makeTexture = frame.CreateFontString, frame.CreateTexture
    rawset(frame, "CreateFontString", function(self, name, layer, font)
      local s = makeString(self, name, layer, font)
      c.fonts[s], c.layers[s], frame.__strings[#frame.__strings + 1] = font, layer, s
      -- The stub lays nothing out. [I] A letter is 8 wide and a line 16 high here: roughly right for the fonts used.
      rawset(s, "GetStringHeight", function(text)
        local wide = text:GetWidth() > 0 and text:GetWidth() or math.huge
        return 16 * math.max(1, math.ceil(#text:GetText() * 8 / wide))
      end)
      return s
    end)
    rawset(frame, "CreateTexture", function(self, name, layer, template, sublevel)
      local t = makeTexture(self, name, layer)
      frame.__textures[#frame.__textures + 1] = t
      T.eq(template, nil)
      c.layers[t] = layer .. (sublevel and " " .. sublevel or "")
      local setAtlas, setTexture = t.SetAtlas, t.SetTexture
      rawset(t, "SetAtlas", function(texture, atlas, ...) -- the stub does not say which of the two came last
        t.__art = atlas
        return setAtlas(texture, atlas, ...)
      end)
      rawset(t, "SetTexture", function(texture, file)
        t.__art = file
        return setTexture(texture, file)
      end)
      return t
    end)
    return frame
  end
  local ns = { Catalog = { byID = {} },
    Away = { Presence = function(kind) c.presence[#c.presence + 1] = kind end, loading = false },
    TankWindow = { IsWatching = function() return c.world.watching end },
    LineEars = { IsLineOut = function() return c.world.lineOut == true end }, LineRow = { Tops = function() return unpack(c.world.tops or {}) end },
    ResidentCard = { Open = function(id) c.opened[#c.opened + 1] = "card " .. id end },
    TripSummary = { Show = function() c.opened[#c.opened + 1] = "trip" end } }
  for _, chunk in ipairs(FILES) do setfenv(chunk, env)("AzerothAquarium", ns) end
  ns.db = { settings = opts.settings or { sound = true, popups = true } }
  ns.bus = ns.EventBus.new(function(err) error(err, 0) end)
  for _, name in ipairs(ns.moduleOrder) do
    local module = ns.modules[name]
    if module.OnAddonLoaded then module:OnAddonLoaded() end
  end
  c.ns = ns
  return c
end

-- One confirmed fish, as ns.Game gives it (living-barrel.md section 2): an ordinary Common, unless changed.
local function fish(changes)
  local result = { kind = "fish", n = 40, item = 990001, name = "Test Snapper", bloated = false, home = true, map = 1429,
    grade = 4, w = 124, q = 1, score = 2, parts = {}, lunker = false, action = "display", reason = "slot", id = 7, firsts = {},
    paidSpecies = false, glimmer = 3, xp = 4, levels = {} }
  for key, v in pairs(changes or {}) do result[key] = v end
  result.caught = result.caught or result.item
  return result
end

local function catch(c, changes) c.ns.bus:Emit("LIVING_CATCH", fish(changes)) end

-- Levels gained at one stroke, as ns.Keeper.add gives them.
local function gain(c, ...)
  local path, levels = c.ns.KeeperPath, {}
  for i, n in ipairs({ ... }) do
    levels[i] = { level = n, purse = 10 * n, reward = path.line(n), rung = path.future(n) }
  end
  c.ns.bus:Emit("LIVING_LEVELS", levels)
  return levels
end

-- Draws frames for this many seconds, 20 a second.
local function pass(c, seconds)
  for _ = 1, math.floor(seconds * 20 + 0.5) do
    c.ctl.advance(0.05)
    for _, frame in ipairs(c.frames) do
      local update = frame:IsVisible() and frame:GetScript("OnUpdate")
      if update then update(frame, 0.05) end
    end
  end
end

-- The one popup the player sees, or nil. Nothing else in this client is a button.
local function popup(c)
  local seen
  for _, frame in ipairs(c.frames) do
    if frame:GetObjectType() == "Button" and frame:IsVisible() and frame:GetAlpha() > 0 then
      T.eq(seen, nil, "one popup at a time")
      seen = frame
    end
  end
  return seen
end

-- Its lines from the top, or nil without a popup.
local function says(c)
  local frame, lines = popup(c), {}
  if not frame then return nil end
  for _, s in ipairs(frame.__strings) do
    local text = rawget(s, "__text") -- the stub raises for one that has none
    if s:IsShown() and text and text ~= "" then lines[#lines + 1] = text end
  end
  return lines
end

T.describe("Which catches make a toast (ui-style.md section 3)", function()
  -- Sim/Trip has a line for every one of them. A toast needs more than that.
  local cases = {
    { "a Common repeat", {}, nil },
    { "an Uncommon with a sheen (gdd.md:642)", { q = 2, sheen = "Gleam", firsts = { sheen = true }, reason = "sheen" }, nil },
    { "a first grade of its species", { firsts = { grade = true }, reason = "grade" }, nil },
    { "a new species", { firsts = { species = true }, reason = "species" }, "New species" },
    { "the first live catch of a species known from old captures", { firstLive = true, reason = "species" },
      "First for the Living Barrel" },
    { "a Rare", { q = 3, reason = "rare" }, "Rare catch" },
    { "an Epic", { q = 4, reason = "rare" }, "Epic catch" },
    { "a Legendary", { q = 5, reason = "rare" }, "Legendary catch" },
    { "a Lunker", { q = 4, grade = 7, lunker = true, reason = "lunker" }, "Lunker!" },
    { "a Rare of a new species", { q = 3, firsts = { species = true }, reason = "species" }, "New species" },
  }
  for _, case in ipairs(cases) do
    T.it(case[1] .. ": " .. (case[3] or "none"), function()
      local c = client()
      catch(c, case[2])
      pass(c, 0.5)
      T.eq((says(c) or {})[1], case[3])
    end)
  end

  T.it("a find that is no fish: none", function()
    local c = client()
    c.ns.bus:Emit("LIVING_CATCH", { kind = "junk", n = 41, item = 990002, name = "Test Boot", action = "log", firsts = {},
      glimmer = 1, xp = 3, levels = {} })
    pass(c, 0.5)
    T.eq(says(c), nil)
  end)
end)

-- What a popup's pictures show, those that can be seen: { [atlas or file] = texture }.
local function art(c)
  local seen = {}
  for _, t in ipairs((popup(c) or { __textures = {} }).__textures) do
    local shows = rawget(t, "__art") -- the harness's own, not the client's
    if shows and t:IsShown() and t:GetAlpha() > 0 then seen[shows] = t end
  end
  return seen
end

-- The last arguments given to a method that the stub only records.
local function last(widget, method)
  for i = #widget.__calls, 1, -1 do
    if widget.__calls[i][1] == method then return { select(2, unpack(widget.__calls[i])) } end
  end
end

-- Where a widget stands: its layer, its size, and its one anchor, with names { [widget] = name } for what it is anchored to.
local function place(c, widget, names)
  T.eq(#widget.__points, 1)
  local words = { c.layers[widget], widget:GetWidth() .. "x" .. widget:GetHeight() }
  for _, v in ipairs(widget.__points[1]) do words[#words + 1] = tostring(names and names[v] or v) end
  return table.concat(words, " ")
end

T.describe("What a toast says and wears (ui-style.md row 18)", function()
  T.it("a new species: name, grade, weight, quality and place, on the lesser art", function()
    local c = client()
    c.ctl.items[990001] = { instant = { [5] = 134300 } }
    catch(c, { firsts = { species = true }, reason = "species" })
    pass(c, 0.3)
    T.deepEq(says(c), { "New species", "Test Snapper", "Hefty · 1.24 lb (rolled)", "Common · Joined the tank" })
    T.eq(popup(c):GetWidth(), 276)
    T.eq(popup(c):GetHeight(), 80)
    local seen = art(c)
    T.truthy(seen["LootToast-LessAwesome"])
    T.truthy(seen["loottoast-itemborder-gold"], "row 18's border for the first tier")
    T.truthy(seen[134300], "the item's own icon")
    T.eq(seen["loottoast-glow"], nil)
    T.eq(seen["loottoast-sheen"], nil)
    T.deepEq(c.sounds, { 51402 })
  end)

  T.it("the TOC's fish for an item whose icon the client lacks", function()
    local c = client()
    c.ctl.api("C_Texture.GetFilenameFromFileDataID", function(file) if file ~= 134300 then return "Interface/File.blp" end end)
    c.ctl.items[990001] = { instant = { [5] = 134300 } }
    catch(c, { q = 3 })
    pass(c, 0.3)
    T.deepEq({ art(c)[134300], art(c)[133888] ~= nil }, { nil, true })
  end)

  T.it("a Bloated fish: its own icon and name, not its parent's", function()
    local c = client()
    c.ctl.items[990001] = { info = { "Test Snapper" }, instant = { [5] = 134300 } }
    c.ctl.items[990011] = { info = { "Bloated Snapper" }, instant = { [5] = 134301 } }
    local result = fish({ caught = 990011, bloated = true, q = 3 })
    result.name = nil -- the loot window gave none
    c.ns.bus:Emit("LIVING_CATCH", result)
    pass(c, 0.3)
    T.truthy(art(c)[134301])
    T.eq(says(c)[2], "Bloated Snapper")
  end)

  T.it("a catch whose loot window gave an empty name: the client's own name for the item", function()
    local c = client()
    c.ctl.items[990001] = { info = { "Test Snapper" }, instant = { [5] = 134300 } }
    local result = fish({ q = 3 })
    result.name = ""
    c.ns.bus:Emit("LIVING_CATCH", result)
    pass(c, 0.3)
    T.eq(says(c)[2], "Test Snapper")
  end)

  T.it("a new species that is Uncommon: the same, with a green border", function()
    local c = client()
    catch(c, { q = 2, firsts = { species = true } })
    pass(c, 0.3)
    T.truthy(art(c)["LootToast-LessAwesome"])
    T.truthy(art(c)["loottoast-itemborder-green"])
    T.eq(says(c)[4], "Uncommon · Joined the tank")
  end)

  -- Row 18, and the tiers' borders. A Lunker is Epic at least (gdd.md:193).
  for _, case in ipairs({
    { "a Rare", { q = 3 }, "blue", "Rare" },
    { "an Epic", { q = 4 }, "purple", "Epic" },
    { "a Legendary", { q = 5 }, "orange", "Legendary" },
    { "a Lunker", { q = 4, grade = 7, lunker = true }, "purple", "Epic" },
    { "a new species that is Rare", { q = 3, firsts = { species = true } }, "blue", "Rare" },
  }) do
    T.it(case[1] .. ": the greater art, its glow and sheen, and the Epic sound", function()
      local c = client()
      catch(c, case[2])
      pass(c, 0.3)
      T.eq(popup(c):GetWidth(), 276)
      T.eq(popup(c):GetHeight(), 96)
      local seen = art(c)
      T.truthy(seen["LootToast-MoreAwesome"])
      T.eq(seen["LootToast-LessAwesome"], nil)
      T.truthy(seen["loottoast-itemborder-" .. case[3]])
      for _, name in ipairs({ "loottoast-glow", "loottoast-sheen" }) do
        T.deepEq(last(seen[name], "SetBlendMode"), { "ADD" }, name)
      end
      T.eq(says(c)[4], case[4] .. " · Joined the tank")
      T.deepEq(c.sounds, { 31578 })
    end)
  end

  T.it("the glow and the sheen pass once, in the toast's first second", function()
    local c = client()
    catch(c, { q = 4 })
    pass(c, 1)
    local seen = art(c)
    T.eq(seen["loottoast-glow"], nil)
    T.eq(seen["loottoast-sheen"], nil)
    T.truthy(seen["LootToast-MoreAwesome"])
  end)

  -- AlertFrameSystems.xml:972-1066 and ItemDisplay.xml:43-58, both in UI/Blizzard_FrameXML: the icon 52 and 22 in, its border
  -- 58 round it, the glow in the middle, the sheen from the left.
  T.it("each picture where Blizzard's loot toast has it", function()
    local c = client()
    catch(c, { q = 3 })
    pass(c, 0.05)
    local toast, seen = popup(c), art(c)
    local names = { [seen[133888]] = "icon" }
    T.eq(seen["LootToast-MoreAwesome"].__points[1][1], "ALL", "the ground fills the toast")
    T.eq(seen["LootToast-MoreAwesome"].__points[1][2], toast)
    T.eq(c.layers[seen["LootToast-MoreAwesome"]], "BACKGROUND")
    T.eq(place(c, seen[133888]), "BORDER 52x52 LEFT 22 0")
    T.eq(place(c, seen["loottoast-itemborder-blue"], names), "ARTWORK 58x58 CENTER icon CENTER")
    T.eq(place(c, seen["loottoast-glow"]), "OVERLAY 286x109 CENTER")
    T.eq(place(c, seen["loottoast-sheen"]), "OVERLAY 171x75 BOTTOMLEFT -10 12")
  end)

  T.it("the glow and the sheen move as Blizzard's do", function()
    local c = client()
    catch(c, { q = 3 })
    pass(c, 0.05)
    local seen = art(c)
    local glow, sheen = seen["loottoast-glow"], seen["loottoast-sheen"]
    -- After this many seconds: how bright each is, and how far the sheen has come. The glow: 0.2 s in, 0.5 s out. The sheen:
    -- 0.1 s in, then 165 to the right in 0.425 s, and out in the last 0.25 s.
    local at = 0.05
    for _, want in ipairs({ { 0.05, 0.25, 0.5, 0 }, { 0.1, 0.5, 1, 0 }, { 0.2, 1, 1, 0.1 / 0.425 }, { 0.4, 0.6, 0.5, 0.3 / 0.425 },
      { 0.45, 0.5, 0.3, 0.35 / 0.425 } }) do
      pass(c, want[1] - at)
      at = want[1]
      T.near(glow:GetAlpha(), want[2], 1e-6, "glow at " .. at)
      T.near(sheen:GetAlpha(), want[3], 1e-6, "sheen at " .. at)
      T.eq(#sheen.__points, 1)
      T.near(sheen.__points[1][2], -10 + 165 * want[4], 1e-6, "sheen's place at " .. at)
    end
  end)

  T.it("its lines beside the icon, in Blizzard's fonts, the name in its quality's colour", function()
    local c = client()
    catch(c, { q = 3 })
    pass(c, 0.3)
    local lines = popup(c).__strings
    local names = { [art(c)[133888]] = "icon", [lines[1]] = "label", [lines[2]] = "name", [lines[3]] = "weight" }
    local want = { "GameFontNormal ARTWORK TOPLEFT icon TOPRIGHT", "GameFontNormalMed3 ARTWORK TOPLEFT label BOTTOMLEFT",
      "GameFontHighlightSmall ARTWORK TOPLEFT name BOTTOMLEFT", "GameFontHighlightSmall ARTWORK TOPLEFT weight BOTTOMLEFT" }
    for i, s in ipairs(lines) do
      local point, to, corner, x, y = unpack(s.__points[1])
      T.eq(table.concat({ c.fonts[s], c.layers[s], point, names[to], corner }, " "), want[i])
      T.truthy(i == 1 and x > 0 or x == 0 and y < 0, "to the right of the icon, or below the line above")
      T.deepEq(last(s, "SetJustifyH"), { "LEFT" })
    end
    T.deepEq(last(lines[2], "SetTextColor"), { 0, 0x70 / 255, 0xdd / 255 })
  end)

  T.it("a long name takes a second line, and nothing else does", function()
    local c = client()
    catch(c, { q = 3, name = "Bloated Bristle Whisker Catfish" })
    pass(c, 0.3)
    local rows = {}
    for i, s in ipairs(popup(c).__strings) do
      T.eq(s:GetWidth(), 180)
      rows[i] = last(s, "SetMaxLines")[1]
    end
    T.deepEq(rows, { 1, 2, 1, 1 })
  end)

  T.it("where the fish went", function()
    for _, case in ipairs({
      { { action = "display" }, "Joined the tank" },
      { { action = "reserve" }, "To the Reserve" },
      { { action = "restock", reason = "full", wanted = "rare" }, "No room: restocked" },
    }) do
      local c = client()
      case[1].q = 3
      catch(c, case[1])
      pass(c, 0.3)
      T.eq(says(c)[4], "Rare · " .. case[2])
    end
  end)

  T.it("a catch without a name is named as the client names it, or by the catalogue", function()
    local c = client()
    c.ns.Catalog.byID[990001] = { name = "Raw Test Snapper" }
    local result = fish({ q = 3 })
    result.name = nil
    c.ns.bus:Emit("LIVING_CATCH", result)
    pass(c, 0.3)
    T.eq(says(c)[2], "Raw Test Snapper")
  end)

  T.it("stands on the screen by itself, above Blizzard's alerts and below its popups", function()
    local c = client()
    catch(c, { q = 3 })
    pass(c, 0.3)
    local toast = popup(c)
    T.eq(toast:GetParent(), c.env.UIParent)
    T.eq(toast:GetFrameStrata(), "HIGH", "a StaticPopup is DIALOG")
    T.eq(#toast.__points, 1)
    local point, x, y = unpack(toast.__points[1])
    T.eq(point, "BOTTOM")
    T.eq(x, 0)
    T.truthy(y > 128 + 101, "clear of an achievement alert, 101 high, at the foot of Blizzard's stack")
  end)

  -- How far its lower edge is from the screen's.
  local function height(c)
    T.eq(#popup(c).__points, 1)
    local point, x, y = unpack(popup(c).__points[1])
    T.deepEq({ point, x }, { "BOTTOM", 0 })
    return y
  end

  -- docs/design/fishing-moment.md section 3, "The toast": "its lower edge 12 above the row".
  T.it("stands 12 above the fishing row when that is higher than its own place", function()
    for _, case in ipairs({ { nil, 250 }, { 100, 250 }, { 238, 250 }, { 239, 251 }, { 272, 284 }, { 660, 672 } }) do
      local c = client()
      c.world.tops = { case[1] }
      catch(c, { q = 3 })
      pass(c, 0.3)
      T.eq(height(c), case[2], "the row's upper edge at " .. tostring(case[1]))
    end
  end)

  T.it("clears both places of a row that comes to another one next, but none above which no toast fits", function()
    for _, case in ipairs({ { { 272, 300 }, 96, 312 }, { { 300, 272 }, 96, 312 }, { { 661 }, 96, 250 }, { { 676 }, 80, 688 }, { { 677 }, 80, 250 },
      { { 700, 272 }, 80, 284 }, { { 272, 700 }, 80, 284 } }) do
      local c = client()
      c.world.tops = case[1]
      catch(c, case[2] == 96 and { q = 3 } or { firsts = { species = true } })
      pass(c, 0.3)
      T.eq(popup(c):GetHeight(), case[2])
      T.eq(height(c), case[3], table.concat(case[1], " "))
    end
  end)

  T.it("stays where it is while it is on the screen, and the next one goes by where the row is then", function()
    local c = client()
    catch(c, { q = 3 })
    pass(c, 0.3)
    c.world.tops = { 300 }
    catch(c, { q = 3, name = "Another" })
    pass(c, 5)
    T.deepEq({ says(c)[2], height(c) }, { "Test Snapper", 250 })
    pass(c, 1.5)
    T.deepEq({ says(c)[2], height(c) }, { "Another", 312 })
    c.world.tops = nil
    c.world.combat = true
    pass(c, 0.1)
    c.world.combat = false
    pass(c, 1)
    T.eq(height(c), 250, "one that comes back after a fight is new on the screen")
  end)

  T.it("falls back to the older loot toast on a client without the atlases, and leaves out what that has not", function()
    local c = client({ lacks = { "LootToast-LessAwesome", "LootToast-MoreAwesome", "loottoast-glow", "loottoast-sheen",
      "loottoast-itemborder-orange" } })
    catch(c, { q = 5 })
    pass(c, 0.3)
    local older = {}
    for _, t in ipairs(popup(c).__textures) do
      local shows = t:IsShown() and rawget(t, "__art")
      if shows == "Interface\\LootFrame\\LootToast" then older[#older + 1] = last(t, "SetTexCoord") end
      T.truthy(shows ~= "loottoast-glow" and shows ~= nil, "no glow, and nothing without a picture")
    end
    -- UI/Blizzard_FrameXML/Mainline/AlertFrameSystems.xml:984 (the ground), :936 (its gold border), :1065 (the sheen)
    T.deepEq(older, { { 0.28222656, 0.55175781, 0.578125, 0.953125 }, { 0.73242188, 0.7890625, 0.57421875, 0.80078125 },
      { 0.56347656, 0.73046875, 0.57421875, 0.8671875 } })
  end)
end)

-- The mouse.
local function enter(frame) frame:GetScript("OnEnter")(frame) end
local function leave(frame) frame:GetScript("OnLeave")(frame) end
-- The client runs OnClick only for the buttons a frame registered for.
local function click(frame, button)
  button = button or "LeftButton"
  local heard = {}
  for _, name in ipairs(last(frame, "RegisterForClicks")) do heard[name] = true end
  T.truthy(heard.AnyUp or heard[button .. "Up"], "it hears the " .. button)
  frame:GetScript("OnClick")(frame, button)
end

T.describe("A toast's time on screen (ui-style.md section 5)", function()
  T.it("comes in 0.2 s, holds 4.05 s and goes in 1.5 s, all by its own frames", function()
    local c = client()
    catch(c, { q = 3 })
    T.eq(popup(c), nil, "not at full strength before its first frame")
    pass(c, 0.1)
    T.eq(#c.ctl.timers + #c.ctl.tickers, 0, "no C_Timer")
    T.near(popup(c):GetAlpha(), 0.5, 0.01)
    pass(c, 0.1)
    T.near(popup(c):GetAlpha(), 1, 0.01)
    pass(c, 4.05)
    T.near(popup(c):GetAlpha(), 1, 0.01)
    pass(c, 0.75)
    T.near(popup(c):GetAlpha(), 0.5, 0.01)
    pass(c, 0.7)
    T.truthy(popup(c), "still going")
    pass(c, 0.1)
    T.eq(popup(c), nil)
  end)

  T.it("the mouse over it stops the clock", function()
    local c = client()
    catch(c, { q = 3 })
    pass(c, 1.25)
    enter(popup(c))
    pass(c, 20)
    T.eq(popup(c):GetAlpha(), 1)
    leave(popup(c))
    pass(c, 3)
    T.near(popup(c):GetAlpha(), 1, 0.01, "the 3 s of its hold that were left")
    pass(c, 0.75)
    T.near(popup(c):GetAlpha(), 0.5, 0.01)
  end)

  T.it("the mouse over it brings one back that was going, for a second after the mouse has left", function()
    local c = client()
    catch(c, { q = 3 })
    pass(c, 5)
    enter(popup(c))
    pass(c, 0.05)
    T.eq(popup(c):GetAlpha(), 1)
    leave(popup(c))
    pass(c, 1)
    T.near(popup(c):GetAlpha(), 1, 0.01)
    pass(c, 0.75)
    T.near(popup(c):GetAlpha(), 0.5, 0.05)
  end)

  T.it("one that comes under a resting mouse still comes in full, and its glow goes", function()
    local c = client()
    catch(c, { q = 3 })
    pass(c, 0.05)
    enter(popup(c))
    pass(c, 2)
    T.eq(popup(c):GetAlpha(), 1)
    T.eq(art(c)["loottoast-glow"], nil)
  end)

  T.it("a long frame under a mouse that is there already takes nothing of its hold", function()
    local c = client()
    catch(c, { q = 3 })
    pass(c, 0.15)
    local toast = popup(c)
    enter(toast)
    toast:GetScript("OnUpdate")(toast, 0.5)
    T.eq(toast:GetAlpha(), 1)
    leave(toast)
    pass(c, 4)
    T.eq(popup(c):GetAlpha(), 1, "4 s of its 4.05")
  end)

  T.it("one long frame, as after a loading screen, does not swallow it", function()
    local c = client()
    catch(c, { q = 3 })
    pass(c, 0.3)
    local toast = popup(c)
    toast:GetScript("OnUpdate")(toast, 30)
    pass(c, 0.05)
    T.eq(popup(c), toast)
    T.eq(toast:GetAlpha(), 1)
  end)
end)

T.describe("The queue", function()
  -- The names of the popups in the order they show, each looked at every 0.5 s until none has come for 3 s.
  local function order(c)
    local names, quiet = {}, 0
    while quiet < 6 do
      local lines = says(c)
      if lines and lines[2] ~= names[#names] then names[#names + 1] = lines[2] end
      quiet = lines and 0 or quiet + 1
      pass(c, 0.5)
    end
    return names
  end

  T.it("shows one at a time: the second catch waits until the first has gone", function()
    local c = client()
    catch(c, { q = 3, name = "First" })
    catch(c, { q = 3, name = "Second" })
    pass(c, 5.6)
    T.eq(says(c)[2], "First")
    pass(c, 0.6)
    T.eq(says(c)[2], "Second")
    T.eq(#c.sounds, 2, "each with its sound, as it shows")
  end)

  T.it("keeps their order", function()
    local c = client()
    for _, name in ipairs({ "First", "Second", "Third", "Fourth" }) do catch(c, { q = 3, name = name }) end
    T.deepEq(order(c), { "First", "Second", "Third", "Fourth" })
  end)

  T.it("a lesser toast after a greater one wears nothing of it", function()
    local c = client()
    catch(c, { q = 3 })
    catch(c, { firsts = { species = true } })
    pass(c, 6.1)
    local seen = art(c)
    T.eq(says(c)[1], "New species")
    T.eq(popup(c):GetHeight(), 80)
    T.truthy(seen["LootToast-LessAwesome"])
    T.eq(seen["loottoast-glow"], nil)
    T.eq(seen["loottoast-sheen"], nil)
    T.deepEq(last(popup(c).__strings[2], "SetTextColor"), { 1, 1, 1 })
  end)
end)

T.describe("A popup that cannot be drawn", function()
  T.it("raises its error once, and the next one shows", function()
    local c = client()
    c.world.combat = true
    catch(c, { q = 3, w = "broken" })
    catch(c, { q = 3, name = "Second" })
    c.world.combat = false
    T.eq(pcall(pass, c, 0.3), false)
    T.eq(popup(c), nil)
    pass(c, 0.4)
    T.eq(says(c)[2], "Second")
  end)
end)

T.describe("The mouse on a toast (ui-style.md section 3)", function()
  T.it("a left click opens the fish's card and puts the toast away", function()
    local c = client()
    catch(c, { q = 3, id = 31, action = "reserve" })
    pass(c, 0.3)
    click(popup(c))
    T.deepEq(c.opened, { "card 31" })
    T.eq(popup(c), nil)
  end)

  T.it("a left click opens the trip summary for a fish that was not kept", function()
    local c = client()
    local result = fish({ q = 3, action = "restock", reason = "full" })
    result.id = nil
    c.ns.bus:Emit("LIVING_CATCH", result)
    pass(c, 0.3)
    click(popup(c))
    T.deepEq(c.opened, { "trip" })
  end)

  T.it("a left click opens the trip summary for a fish that has been released since", function()
    local c = client()
    catch(c, { q = 3, id = 31 })
    pass(c, 0.3)
    c.ns.ResidentCard.Open = function() return false end -- as the real one answers for a fish that is not there
    click(popup(c))
    T.deepEq(c.opened, { "trip" })
  end)

  T.it("a left click opens the trip summary while there is no card, and nothing while there is neither", function()
    local c = client()
    c.ns.ResidentCard = {}
    catch(c, { q = 3 })
    pass(c, 0.3)
    click(popup(c))
    T.deepEq(c.opened, { "trip" })
    c.ns.TripSummary = {}
    catch(c, { q = 3 })
    pass(c, 0.3)
    click(popup(c))
    T.deepEq(c.opened, { "trip" })
    T.eq(popup(c), nil)
  end)

  T.it("a right click puts it away and opens nothing; the next one follows", function()
    local c = client()
    catch(c, { q = 3, name = "First" })
    catch(c, { q = 3, name = "Second" })
    pass(c, 0.3)
    click(popup(c), "RightButton")
    T.eq(popup(c), nil)
    T.deepEq(c.opened, {})
    pass(c, 0.4)
    T.eq(says(c)[2], "Second")
  end)

  T.it("a click is presence, like one on the tank (idle-progression.md section 2.1)", function()
    local c = client()
    catch(c, { q = 3 })
    pass(c, 0.3)
    T.deepEq(c.presence, {})
    click(popup(c), "RightButton")
    T.deepEq(c.presence, { "click" })
  end)

  T.it("a script that the client still runs for a toast that has gone does nothing", function()
    local c = client()
    catch(c, { q = 3 })
    pass(c, 0.3)
    local toast = popup(c)
    click(toast, "RightButton")
    toast:GetScript("OnUpdate")(toast, 0.05)
    enter(toast)
    leave(toast)
    click(toast)
    T.eq(popup(c), nil)
    T.deepEq(c.opened, {})
  end)

  T.it("nor does it touch the popup that has come after, of whichever kind", function()
    local c = client()
    catch(c, { q = 3 })
    pass(c, 0.3)
    local toast = popup(c)
    click(toast, "RightButton")
    c.ns.bus:Emit("LIVING_LEVELS", { { level = 2, purse = 20, reward = "naming your residents" } })
    pass(c, 0.5)
    local banner = popup(c)
    local function late(old, new)
      T.truthy(new ~= old)
      for _ = 1, 20 do old:GetScript("OnUpdate")(old, 0.5) end
      enter(old)
      leave(old)
      click(old)
      T.eq(popup(c), new)
      T.deepEq(c.opened, {})
    end
    late(toast, banner)
    click(banner)
    catch(c, { q = 3 })
    pass(c, 0.1)
    late(banner, toast)
    enter(toast)
    leave(banner)
    pass(c, 10)
    T.eq(popup(c), toast, "the mouse that left the other one is still on this one")
  end)

  T.it("the mouse that rested on the last toast does not hold the next", function()
    local c = client()
    catch(c, { q = 3, name = "First" })
    catch(c, { q = 3, name = "Second" })
    pass(c, 0.3)
    enter(popup(c))
    click(popup(c), "RightButton")
    pass(c, 6.1)
    T.eq(popup(c), nil)
  end)
end)

-- How often a kit was played. Blizzard's dialogs play their own.
local function played(c, kit)
  local n = 0
  for _, sound in ipairs(c.sounds) do if sound == kit then n = n + 1 end end
  return n
end

-- Nothing of ours is on screen or at work.
local function atRest(c)
  for _, frame in ipairs(c.frames) do if frame:IsShown() then return false end end
  return true
end

T.describe("A popup waits (ui-style.md section 5; keepers-path.md section 5.2)", function()
  local SECRET = {}
  local function dialog(c, up)
    c.env.StaticPopupDialogs.AAQ_TEST = { text = "Test?", button1 = "OK" }
    if up then c.env.StaticPopup_Show("AAQ_TEST") else c.env.StaticPopup_Hide("AAQ_TEST") end
  end
  local causes = {
    { "in combat", "combat", function(c, on) c.world.combat = on end },
    { "while the client keeps it secret whether there is combat", "combat", function(c, on)
      c.env.issecretvalue = function(v) return v == SECRET end
      c.world.combat = on and SECRET
    end },
    { "in an instance", "instance", function(c, on) c.world.inside = on end },
    { "while nobody can say whether this is an instance", "instance", function(c, on)
      if on then c.world.inside = nil else c.world.inside = false end
    end },
    { "while a game dialog is up", "dialog", dialog },
    { "in the Watch view", "watch", function(c, on) c.world.watching = on end },
    { "through a loading screen", "loading",
      function(c, on) c.ctl.fire(on and "LOADING_SCREEN_ENABLED" or "LOADING_SCREEN_DISABLED") end },
    { "while the tank window waits for the world", "loading", function(c, on) c.ns.Away.loading = on end },
    { "while the whole interface is hidden", "hidden", function(c, on) c.env.UIParent:SetShown(not on) end },
  }
  for kind, name in pairs({ [0] = "Combat", "Encounter", "ChallengeMode", "PvPMatch", "Map", "Chat" }) do
    causes[#causes + 1] = { "under the addon restriction " .. name, "restricted",
      function(c, on) c.world.restricted = on and kind or nil end }
  end
  -- The stub has the first six. The client makes some of the others only when they are first opened. From
  -- ReadyCheckFrame on they are its own questions that are no StaticPopup, and the last five its large windows at HIGH or above.
  for _, name in ipairs({ "QuestFrame", "GossipFrame", "MerchantFrame", "MailFrame", "BankFrame", "TradeFrame",
    "ItemTextFrame", "PetitionFrame", "GuildRegistrarFrame", "TabardFrame", "GuildBankFrame", "AuctionHouseFrame",
    "ClassTrainerFrame", "PetStableFrame", "TaxiFrame", "FlightMapFrame", "LootFrame", "GameMenuFrame",
    "GuildRenameFrame", "ReadyCheckFrame", "GroupLootFrame1", "GroupLootFrame2", "GroupLootFrame3", "GroupLootFrame4",
    "GamepadGroupLootRollFrame", "BonusRollFrame", "PlayerChoiceFrame", "ReportFrame", "SettingsPanel", "HelpFrame",
    "SplashFrame", "SubscriptionInterstitialFrame" }) do
    causes[#causes + 1] = { "while the client's " .. name .. " is open", "window", function(c, on)
      if not rawget(c.env, name) then c.env.CreateFrame("Frame", name, c.env.UIParent) end
      c.env[name]:SetShown(on)
    end }
  end

  for _, cause in ipairs(causes) do
    T.it(cause[1] .. ", and shows after", function()
      local c, block = client(), cause[3]
      T.eq(c.ns.Popups.Blocked(), nil)
      block(c, true)
      T.eq(c.ns.Popups.Blocked(), cause[2])
      catch(c, { q = 3 })
      pass(c, 3)
      T.eq(popup(c), nil)
      T.eq(played(c, 31578), 0, "no sound without a picture")
      block(c, false)
      pass(c, 0.5)
      T.truthy(popup(c))
      T.eq(played(c, 31578), 1)
    end)
  end

  T.it("leaves the screen when the way is no longer clear, and comes back for the time it had left", function()
    local c = client()
    catch(c, { q = 3 })
    pass(c, 1.25)
    c.world.combat = true
    pass(c, 0.05)
    T.eq(popup(c), nil, "with the very next frame")
    pass(c, 20)
    c.world.combat = false
    pass(c, 0.3)
    T.eq(popup(c):GetAlpha(), 1)
    T.eq(#c.sounds, 1, "it was heard already")
    T.eq(art(c)["loottoast-glow"], nil, "and its glow was seen")
    pass(c, 2.5)
    T.eq(popup(c):GetAlpha(), 1)
    pass(c, 2.2)
    T.eq(popup(c), nil)
  end)

  -- The client delivers a click between two frames, so the fight can begin between the last look at the way and the click.
  T.it("a click that comes after a fight has begun, before the next frame, opens nothing, and the popup comes back", function()
    for _, button in ipairs({ "LeftButton", "RightButton" }) do
      local c = client()
      catch(c, { q = 3, name = "First", id = 31 })
      pass(c, 1)
      local toast = popup(c)
      c.world.combat = true
      click(toast, button)
      T.deepEq(c.opened, {}, button)
      T.eq(popup(c), nil, "it goes at once")
      pass(c, 20)
      T.eq(popup(c), nil)
      c.world.combat = false
      pass(c, 0.5)
      T.eq((says(c) or {})[2], "First", button)
      pass(c, 4)
      T.truthy(popup(c), "for the time it had left")
      click(popup(c))
      T.deepEq(c.opened, { "card 31" })
      T.eq(popup(c), nil)
    end
  end)

  T.it("a loading screen takes one off the screen though the client draws no frame, and a waiting level goes first", function()
    local c = client()
    catch(c, { q = 3, name = "First" })
    pass(c, 1)
    c.ns.bus:Emit("LIVING_LEVELS", { { level = 2, purse = 20, reward = "naming your residents" } })
    c.ctl.fire("LOADING_SCREEN_ENABLED")
    T.eq(popup(c), nil)
    c.ctl.fire("LOADING_SCREEN_DISABLED")
    pass(c, 0.8)
    T.eq(says(c)[1], "Keeper Level 2")
    click(popup(c))
    pass(c, 0.4)
    T.eq(says(c)[2], "First")
  end)

  T.it("a banner too comes back in silence, for the time it had left", function()
    local c = client()
    c.ns.bus:Emit("LIVING_LEVELS", { { level = 2, purse = 20, reward = "naming your residents" } })
    pass(c, 2.5)
    c.world.combat = true
    pass(c, 3)
    c.world.combat = false
    pass(c, 0.3)
    T.eq(says(c)[1], "Keeper Level 2")
    pass(c, 1.8)
    T.eq(popup(c):GetAlpha(), 1)
    pass(c, 1.2)
    T.eq(popup(c), nil)
    T.deepEq(c.sounds, { 888 })
  end)

  T.it("one that was going already does not come back", function()
    local c = client()
    catch(c, { q = 3 })
    catch(c, { q = 3, name = "Second" })
    pass(c, 4.5)
    c.world.combat = true
    pass(c, 10)
    c.world.combat = false
    pass(c, 0.5)
    T.eq(says(c)[2], "Second")
  end)

  T.it("one that had to go comes back before the toasts behind it, but after a level", function()
    local c = client()
    catch(c, { q = 3, name = "First" })
    catch(c, { q = 3, name = "Second" })
    pass(c, 1)
    c.world.combat = true
    pass(c, 0.3)
    c.ns.bus:Emit("LIVING_LEVELS", { { level = 2, purse = 20, reward = "naming your residents" } })
    c.world.combat = false
    pass(c, 0.8)
    T.eq(says(c)[1], "Keeper Level 2")
    click(popup(c))
    pass(c, 0.4)
    T.eq(says(c)[2], "First")
    click(popup(c), "RightButton")
    pass(c, 0.4)
    T.eq(says(c)[2], "Second")
  end)

  T.it("a level that comes in the moment combat begins goes before the toast that has to go", function()
    local c = client()
    catch(c, { q = 3, name = "First" })
    pass(c, 1)
    c.world.combat = true
    c.ns.bus:Emit("LIVING_LEVELS", { { level = 2, purse = 20, reward = "naming your residents" } })
    pass(c, 0.3)
    c.world.combat = false
    pass(c, 0.8)
    T.eq(says(c)[1], "Keeper Level 2")
  end)

  T.it("a level that waits behind a toast goes first when that toast has to go, and takes in the next level", function()
    for _, more in ipairs({ false, true }) do
      local c = client()
      catch(c, { q = 3, name = "First" })
      pass(c, 1)
      c.ns.bus:Emit("LIVING_LEVELS", { { level = 2, purse = 20, reward = "naming your residents" } })
      pass(c, 1)
      c.world.combat = true
      pass(c, 0.3)
      if more then c.ns.bus:Emit("LIVING_LEVELS", { { level = 3, purse = 30, reward = "companion slot 1" } }) end
      c.world.combat = false
      pass(c, 0.8)
      T.eq(says(c)[1], more and "Keeper Level 3" or "Keeper Level 2")
      click(popup(c))
      pass(c, 0.4)
      T.eq(says(c)[2], "First")
    end
  end)

  T.it("a level that comes between two toasts goes before the second", function()
    local c = client()
    catch(c, { q = 3, name = "First" })
    catch(c, { q = 3, name = "Second" })
    pass(c, 0.3)
    click(popup(c), "RightButton")
    c.ns.bus:Emit("LIVING_LEVELS", { { level = 2, purse = 20, reward = "naming your residents" } })
    pass(c, 0.5)
    T.eq(says(c)[1], "Keeper Level 2")
  end)

  T.it("with nothing left to show, nothing is at work, in combat too", function()
    local c = client()
    T.eq(atRest(c), true, "nor before the first popup")
    catch(c, { q = 3 })
    pass(c, 4.5)
    c.world.combat = true
    pass(c, 0.5)
    T.eq(atRest(c), true)
  end)

  T.it("the mouse left behind when a toast had to go does not hold it later", function()
    local c = client()
    catch(c, { q = 3 })
    pass(c, 0.3)
    enter(popup(c))
    c.world.combat = true
    pass(c, 1)
    c.world.combat = false
    pass(c, 7)
    T.eq(popup(c), nil)
  end)

  T.it("while it waits, looks at most four times a second whether the way is clear", function()
    local c = client()
    c.world.combat = true
    catch(c, { q = 3 })
    c.looks = 0
    pass(c, 10)
    T.truthy(c.looks <= 40 and c.looks > 30, c.looks)
  end)

  T.it("on a client without one of the windows, asks for the others", function()
    local c = client()
    c.env.BankFrame = nil
    T.eq(c.ns.Popups.Blocked(), nil)
    c.env.TradeFrame:Show()
    T.truthy(c.ns.Popups.Blocked())
  end)
end)

T.describe("A crowd of catches", function()
  -- Combat holds them back, so that n of them wait. Then every line that shows, toast after toast.
  local function crowd(c, n, first)
    c.world.combat = true
    for i = first or 1, n do catch(c, { q = 3, name = "Fish " .. i }) end
  end
  local function parade(c)
    c.world.combat = false
    pass(c, 0.5)
    local shown = {}
    while popup(c) do
      local lines = says(c)
      shown[#shown + 1] = #lines == 4 and lines[2] or table.concat(lines, " / ")
      click(popup(c), "RightButton")
      pass(c, 0.5)
    end
    return shown
  end

  T.it("five wait each for themselves", function()
    local c = client()
    crowd(c, 5)
    T.deepEq(parade(c), { "Fish 1", "Fish 2", "Fish 3", "Fish 4", "Fish 5" })
  end)

  T.it("the sixth and the rest join one last toast", function()
    local c = client()
    crowd(c, 6)
    T.deepEq(parade(c), { "Fish 1", "Fish 2", "Fish 3", "Fish 4", "Fish 5",
      "and 1 more notable catch / Click for the trip summary" })
    c = client()
    crowd(c, 8)
    T.deepEq(parade(c), { "Fish 1", "Fish 2", "Fish 3", "Fish 4", "Fish 5",
      "and 3 more notable catches / Click for the trip summary" })
  end)

  T.it("the one that had to leave the screen has shown already, and counts for none of the five", function()
    local c = client()
    catch(c, { q = 3, name = "Fish 1" })
    pass(c, 1)
    crowd(c, 6, 2)
    T.deepEq(parade(c), { "Fish 1", "Fish 2", "Fish 3", "Fish 4", "Fish 5", "Fish 6" })
    c = client()
    catch(c, { q = 3, name = "Fish 1" })
    pass(c, 1)
    crowd(c, 4, 2)
    pass(c, 1)
    crowd(c, 8, 5)
    T.deepEq(parade(c), { "Fish 1", "Fish 2", "Fish 3", "Fish 4", "Fish 5", "Fish 6",
      "and 2 more notable catches / Click for the trip summary" })
  end)

  T.it("a last toast that had to leave the screen takes in a new catch, and shows for its whole hold again", function()
    local c = client()
    crowd(c, 6)
    c.world.combat = false
    pass(c, 0.5)
    for _ = 1, 5 do
      click(popup(c), "RightButton")
      pass(c, 0.5)
    end
    pass(c, 3)
    crowd(c, 7, 7)
    pass(c, 1)
    c.world.combat = false
    pass(c, 3.9)
    T.eq(says(c)[1], "and 2 more notable catches")
    T.eq(popup(c):GetAlpha(), 1)
  end)

  T.it("the last toast is a small one, and opens the trip summary", function()
    local c = client()
    crowd(c, 8)
    c.world.combat = false
    pass(c, 0.5)
    for _ = 1, 5 do
      click(popup(c), "RightButton")
      pass(c, 0.5)
    end
    T.eq(popup(c):GetHeight(), 80)
    local seen = art(c)
    T.truthy(seen["LootToast-LessAwesome"])
    T.truthy(seen["loottoast-itemborder-gold"])
    T.truthy(seen[133888], "the addon's own fish icon")
    T.eq(c.sounds[#c.sounds], 51402)
    click(popup(c))
    T.deepEq(c.opened, { "trip" })
  end)

  T.it("a catch behind the last toast joins it, so that nothing overtakes, and later ones wait for themselves again", function()
    local c = client()
    crowd(c, 7)
    c.world.combat = false
    pass(c, 0.5)
    click(popup(c), "RightButton")
    pass(c, 0.5)
    crowd(c, 8, 8)
    T.deepEq(parade(c), { "Fish 2", "Fish 3", "Fish 4", "Fish 5",
      "and 3 more notable catches / Click for the trip summary" })
    crowd(c, 10, 9)
    T.deepEq(parade(c), { "Fish 9", "Fish 10" })
  end)
end)

T.describe("The player's switches (ui-style.md section 6)", function()
  T.it("popups off: none shows, and none is kept for later", function()
    local c = client({ settings = { sound = true, popups = false } })
    catch(c, { q = 3 })
    pass(c, 1)
    T.eq(popup(c), nil)
    T.deepEq(c.sounds, {})
    T.eq(atRest(c), true)
    c.ns.db.settings.popups = true
    catch(c, { q = 3, name = "Later" })
    pass(c, 0.3)
    T.eq(says(c)[2], "Later")
  end)

  T.it("popups switched off while some show or wait: they go, and stay away", function()
    local c = client()
    catch(c, { q = 3 })
    catch(c, { q = 3 })
    pass(c, 0.5)
    c.ns.db.settings.popups = false
    pass(c, 0.3)
    T.eq(atRest(c), true)
    c.ns.db.settings.popups = true
    catch(c, { q = 3, name = "Later" })
    pass(c, 0.3)
    T.eq(says(c)[2], "Later")
  end)

  T.it("popups switched off for one frame only, while some wait: they are gone", function()
    local c = client()
    c.world.combat = true
    catch(c, { q = 3 })
    c.ns.db.settings.popups = false
    pass(c, 0.05)
    c.ns.db.settings.popups = true
    c.world.combat = false
    catch(c, { q = 3, name = "Later" })
    pass(c, 0.3)
    T.eq(says(c)[2], "Later")
  end)

  T.it("a save without the setting, or without settings, shows them", function()
    local c = client({ settings = { sound = true } })
    catch(c, { q = 3 })
    pass(c, 0.3)
    T.truthy(popup(c))
    c = client()
    c.ns.db = {}
    catch(c, { q = 3 })
    pass(c, 0.3)
    T.truthy(popup(c))
  end)

  -- docs/design/fishing-moment.md section 4: "None of ours from cast to loot: a splash in the tank could be taken for the bite. [...] A
  -- toast that falls due while the next line is out appears silently."
  T.it("a toast and a banner that come while a line is out show in silence, and stay silent; the next ones sound again", function()
    local c = client()
    catch(c, { q = 3 })
    pass(c, 0.3)
    T.deepEq(c.sounds, { 31578 }, "no line is out yet")
    catch(c, { q = 3, name = "Another" })
    gain(c, 2)
    c.world.lineOut = true
    pass(c, 6)
    T.eq(says(c)[1], "Keeper Level 2")
    pass(c, 6)
    T.eq(says(c)[2], "Another")
    c.world.lineOut = false
    pass(c, 1)
    T.eq(says(c)[2], "Another")
    T.deepEq(c.sounds, { 31578 })
    pass(c, 6)
    catch(c, { q = 3 })
    gain(c, 3)
    pass(c, 7)
    T.eq(#c.sounds, 3)
  end)

  T.it("sounds off: they show in silence", function()
    local c = client({ settings = { sound = false, popups = true } })
    catch(c, { q = 3 })
    catch(c, { firsts = { species = true } })
    pass(c, 7)
    T.truthy(popup(c))
    T.deepEq(c.sounds, {})
  end)
end)

T.describe("The level-up banner (ui-style.md row 20; keepers-path.md section 5.2)", function()
  T.it("names the level, what it brings and its purse", function()
    local c = client()
    gain(c, 4)
    pass(c, 1)
    T.deepEq(says(c), { "Keeper Level 4", "The Glass Tank on sale · 40 Glimmer" })
    T.deepEq(c.sounds, { 888 })
    local lines = popup(c).__strings
    T.eq(c.fonts[lines[1]], "GameFont_Gigantic")
    T.eq(c.fonts[lines[2]], "SystemFont_Shadow_Large")
    T.deepEq(c.opened, {})
  end)

  T.it("does not label available rewards as future ones", function()
    local c = client()
    gain(c, 6)
    pass(c, 1)
    T.eq(says(c)[2], "The murloc gleaner on sale · a talent point · 60 Glimmer")
  end)

  T.it("labels a visitor as future even beside a present talent point", function()
    local c = client()
    gain(c, 8)
    pass(c, 1)
    T.eq(says(c)[2], "Visitors (arrives with R6) · a talent point · 80 Glimmer")
  end)

  T.it("stands where Blizzard's does and wears its art", function()
    local c = client()
    gain(c, 4)
    pass(c, 1)
    local banner = popup(c)
    T.eq(banner:GetParent(), c.env.UIParent)
    T.deepEq(banner.__points, { { "TOP", 0, -190 } })
    T.eq(banner:GetFrameStrata(), "HIGH")
    T.eq(banner:GetWidth(), 418)
    T.eq(banner:GetHeight(), 72, "Blizzard's least height")
    local worn = {}
    for _, t in ipairs(banner.__textures) do
      if t:IsShown() then worn[#worn + 1] = rawget(t, "__art") end
    end
    table.sort(worn)
    T.deepEq(worn, { "LevelUp-Bar-Gold", "LevelUp-Bar-Gold", "LevelUp-Dot-Gold", "LevelUp-Glow-Gold", "LevelUp-Shadow-Upper" })
    -- EventToastManager.xml:572-624: the ground at the foot, the lines at both edges, over it. The glow stands on the lower
    -- line and the dot lies on it, as in EventToastManagerSideDisplay (:706-722).
    local stands = {}
    for i, t in ipairs(banner.__textures) do stands[i] = place(c, t, { [banner] = "banner" }) end
    T.deepEq(stands, { "BACKGROUND 0 326x103 BOTTOM", "BACKGROUND 2 418x7 TOP", "BACKGROUND 2 418x7 BOTTOM",
      "BACKGROUND 1 224x115 BOTTOM", "BACKGROUND 3 21x22 CENTER banner BOTTOM" })
    T.near(art(c)["LevelUp-Shadow-Upper"]:GetAlpha(), 0.6)
  end)

  T.it("its rewards stand under its title, inside it", function()
    local c = client()
    gain(c, 4)
    pass(c, 1)
    local title, rewards = unpack(popup(c).__strings)
    local point, x, y = unpack(title.__points[1])
    T.eq(point, "TOP")
    T.eq(x, 0)
    T.truthy(y < -7, "clear of the line, 7 high")
    local names = { [title] = "title" }
    local at, to, corner, dx, dy = unpack(rewards.__points[1])
    T.eq(table.concat({ at, names[to], corner, dx }, " "), "TOP title BOTTOM 0")
    T.truthy(dy < 0)
    T.truthy(rewards:GetWidth() < 418)
    T.eq(c.layers[title] .. " " .. c.layers[rewards], "ARTWORK ARTWORK")
  end)

  T.it("comes in 0.5 s, holds 4 s and goes in 1 s", function()
    local c = client()
    gain(c, 4)
    pass(c, 0.25)
    T.near(popup(c):GetAlpha(), 0.5, 0.01)
    pass(c, 4.25)
    T.near(popup(c):GetAlpha(), 1, 0.01)
    pass(c, 0.5)
    T.near(popup(c):GetAlpha(), 0.5, 0.01)
    pass(c, 0.55)
    T.eq(popup(c), nil)
  end)

  T.it("a mouse that rests there does not hold it", function()
    local c = client()
    gain(c, 4)
    pass(c, 0.5)
    enter(popup(c))
    pass(c, 5.1)
    T.eq(popup(c), nil)
  end)

  T.it("a click of any button dismisses it, and opens nothing", function()
    for _, button in ipairs({ "LeftButton", "RightButton", "MiddleButton", "Button4" }) do
      local c = client()
      gain(c, 4)
      pass(c, 0.5)
      click(popup(c), button)
      T.eq(popup(c), nil)
      T.deepEq(c.opened, {})
    end
  end)

  T.it("two levels at one stroke are one banner", function()
    local c = client()
    gain(c, 2, 3)
    pass(c, 1)
    T.deepEq(says(c), { "Keeper Level 3",
      "Naming your residents · companion slot 1 and the turtle steward · 50 Glimmer" })
    pass(c, 6)
    T.eq(popup(c), nil)
  end)

  local THREE_AND_FOUR = { "Keeper Level 4",
    "Companion slot 1 and the turtle steward · the Glass Tank on sale · 70 Glimmer" }

  T.it("a level that comes while one shows joins it, and the whole holds its 4 s", function()
    local c = client()
    local levels = gain(c, 3)
    pass(c, 3)
    gain(c, 4)
    T.eq(#levels, 1, "the event's own list stays as it was")
    pass(c, 0.05)
    T.deepEq(says(c), THREE_AND_FOUR)
    pass(c, 3.9)
    T.eq(popup(c):GetAlpha(), 1)
    pass(c, 1.2)
    T.eq(popup(c), nil)
    T.deepEq(c.sounds, { 888 }, "one banner, one sound")
  end)

  T.it("a level that comes while one goes brings it back", function()
    local c = client()
    gain(c, 3)
    pass(c, 5)
    gain(c, 4)
    pass(c, 0.05)
    T.deepEq(says(c), THREE_AND_FOUR)
    T.eq(popup(c):GetAlpha(), 1)
  end)

  T.it("a level that comes while one waits joins it", function()
    local c = client()
    c.world.combat = true
    gain(c, 3)
    pass(c, 1)
    gain(c, 4)
    c.world.combat = false
    pass(c, 0.8)
    T.deepEq(says(c), THREE_AND_FOUR)
    pass(c, 6)
    T.eq(popup(c), nil)
  end)

  T.it("a level that comes in combat, after the banner had to go, joins it too", function()
    local c = client()
    gain(c, 3)
    pass(c, 1)
    c.world.combat = true
    pass(c, 0.3)
    gain(c, 4)
    pass(c, 0.3)
    T.eq(popup(c), nil)
    c.world.combat = false
    pass(c, 0.3)
    T.deepEq(says(c), THREE_AND_FOUR)
  end)

  T.it("comes after the toast on screen and before those that wait", function()
    local c = client()
    catch(c, { q = 3, name = "First" })
    catch(c, { q = 3, name = "Second" })
    gain(c, 4)
    pass(c, 0.5)
    local shown = {}
    while popup(c) do
      shown[#shown + 1] = says(c)[1] == "Keeper Level 4" and "level" or says(c)[2]
      click(popup(c), "RightButton")
      pass(c, 0.5)
    end
    T.deepEq(shown, { "First", "level", "Second" })
  end)

  T.it("grows with a text of several lines, which it holds", function()
    local c = client()
    gain(c, 2, 3, 4, 5, 6)
    pass(c, 1)
    local banner = popup(c)
    local title, rewards = banner.__strings[1], banner.__strings[2]
    T.truthy(rewards:GetStringHeight() > 32, "three lines at least")
    local top, gap = -title.__points[1][3], -rewards.__points[1][5]
    T.truthy(top + title:GetStringHeight() + gap + rewards:GetStringHeight() + 7 <= banner:GetHeight(), "over the lower line")
    c.ns.bus:Emit("LIVING_LEVELS", {})
    click(banner)
    gain(c, 7)
    pass(c, 1)
    T.eq(banner:GetHeight(), 72, "and shrinks again")
  end)

  T.it("no level, no banner", function()
    local c = client()
    c.ns.bus:Emit("LIVING_LEVELS", {})
    pass(c, 1)
    T.eq(popup(c), nil)
  end)

  T.it("falls back to the older level-up art, and leaves out what that has not", function()
    local c = client({ lacks = { "LevelUp-Bar-Gold", "LevelUp-Glow-Gold", "LevelUp-Dot-Gold", "LevelUp-Shadow-Upper" } })
    gain(c, 4)
    pass(c, 1)
    local corners = {}
    for _, t in ipairs(popup(c).__textures) do
      if t:IsShown() then
        T.eq(rawget(t, "__art"), 397908, "LevelUpTex in the client's file manifest (ui-style.md Sources [S3])")
        corners[#corners + 1] = table.concat(last(t, "SetTexCoord"), " ") .. " " .. t:GetWidth() .. "x" .. t:GetHeight()
      end
    end
    -- UI/Blizzard_BoostTutorial/Blizzard_TutorialMainFrame.xml:23 (the ground) and :7 (a line), at the atlases' sizes
    T.deepEq(corners, { "0.00195313 0.6386719 0.03710938 0.23828125 326x103", "0.00195313 0.81835938 0.01953125 0.03320313 418x7",
      "0.00195313 0.81835938 0.01953125 0.03320313 418x7" })
  end)

  T.it("popups off, and sounds off", function()
    local c = client({ settings = { sound = true, popups = false } })
    gain(c, 4)
    pass(c, 1)
    T.eq(popup(c), nil)
    c = client({ settings = { sound = false, popups = true } })
    gain(c, 4)
    pass(c, 1)
    T.truthy(popup(c))
    T.deepEq(c.sounds, {})
  end)
end)

T.describe("A login", function()
  T.it("a catch and its level show one after the other, and no window opens", function()
    local env, ctl = W.new()
    ctl.api("InCombatLockdown", function() return false end)
    ctl.api("IsInInstance", function() return false, "none" end)
    local made, create = {}, env.CreateFrame
    env.CreateFrame = function(...)
      made[#made + 1] = create(...)
      return made[#made]
    end
    local ns = W.boot(env)
    ns.db.settings.line = false -- the fishing row is no popup: tests/test_linerow.lua
    ns.LineEars.Refresh()
    local before = #made
    made[before + 1] = ns.Popups.frame
    ns.bus:Emit("LIVING_CATCH", fish({ firsts = { species = true }, reason = "species" }))
    ns.bus:Emit("LIVING_LEVELS", { { level = 2, purse = 20, reward = ns.KeeperPath.line(2) } })
    local shown = {}
    for _ = 1, 240 do -- 12 s
      for i = before + 1, #made do
        local frame = made[i]
        if frame:IsVisible() and frame:GetScript("OnUpdate") then frame:GetScript("OnUpdate")(frame, 0.05) end
        if frame:IsVisible() and frame:GetObjectType() == "Button" and shown[#shown] ~= frame then shown[#shown + 1] = frame end
      end
    end
    T.deepEq(ctl.errors, {})
    T.eq(#shown, 2)
    T.eq(shown[1]:GetWidth(), 276, "the toast")
    T.eq(shown[2]:GetWidth(), 418, "the banner")
    for i = before + 1, #made do T.eq(made[i]:IsShown(), false, "all is quiet again, the queue too") end
    for _, name in ipairs(env.UISpecialFrames) do T.eq(env[name]:IsShown(), false, name) end
    T.deepEq(ctl.errors, {})
    T.deepEq(ns.db.capture.errors, {})
  end)

  T.it("an error in a popup goes into the capture, as every other of ours", function()
    local env, ctl = W.new()
    ctl.api("IsInInstance", function() return false, "none" end)
    local ns = W.boot(env)
    ns.Away.loading = true
    ns.bus:Emit("LIVING_CATCH", fish({ q = 3, w = "broken" }))
    ns.Away.loading = false
    local queue = ns.Popups.frame
    T.eq(pcall(queue:GetScript("OnUpdate"), queue, 1), false)
    T.eq(#ns.db.capture.errors, 1)
    T.eq(ns.db.capture.errors[1].where, "Popups:queue")
  end)
end)
