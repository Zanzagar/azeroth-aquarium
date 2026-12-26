-- UI/Kit: the pieces every Living Barrel window shares (docs/design/brief.md#decided-blizzlike-ui-2026-12-01, by the rules
-- of docs/design/ui-style.md sections 1 and 2), through ns.Kit on the stub client. Stub-verified only: whether Forever has
-- these templates, atlases and files, and how they look there, is for ui-style.md section 9's probes.
local T = ...
local W = dofile("tests/stubs/wow_env.lua")

local WHITE_FRAME = "Interface\\Common\\WhiteIconFrame"

-- What Kit.lua uses of the addon, in the TOC's order. The whole addon takes 30 ms to load, and each test wants a client of
-- its own; "A login" at the end runs the whole.
local FILES = {}
for _, path in ipairs({ "Core/SavedData.lua", "Sim/Rolls.lua", "Sim/Pity.lua", "Data/Constants.lua", "Adapters/WoWEnv.lua", "UI/Kit.lua" }) do
  FILES[#FILES + 1] = assert(loadfile("AzerothAquarium/" .. path))
end
local function loadKit(env)
  local ns = { Catalog = { byID = {} }, Away = { Presence = function() end } }
  for _, chunk in ipairs(FILES) do setfenv(chunk, env)("AzerothAquarium", ns) end
  return ns
end

-- A client with Kit loaded. opts:
--   sound     settings.sound (on unless false)
--   lacks     names of templates and atlases, and file IDs, that the client says it does not have
--   mute      true: the client has none of the three probes, so it cannot say what it has
-- The layer of every texture and font string made on a frame is in ctl.layers, a string's font object in ctl.strings, every
-- PlaySound in ctl.sounds, and every question a probe asks in ctl.asked. CreateFrame refuses a template the client lacks, as
-- the real one does, and counts that in ctl.refused.
local function client(opts)
  opts = opts or {}
  local env, ctl = W.new()
  local lacks = {}
  for _, name in ipairs(opts.lacks or {}) do lacks[name] = true end
  ctl.refused = 0
  ctl.sounds, ctl.asked, ctl.made, ctl.strings, ctl.layers = {}, {}, {}, {}, {}
  ctl.api("PlaySound", function(kit) ctl.sounds[#ctl.sounds + 1] = kit end)
  local function probe(path, has)
    ctl.api(path, function(name)
      ctl.asked[name] = (ctl.asked[name] or 0) + 1
      if not lacks[name] then return has end
    end)
  end
  if not opts.mute then
    probe("C_XMLUtil.GetTemplateInfo", {})
    probe("C_Texture.GetAtlasInfo", {})
    probe("C_Texture.GetFilenameFromFileDataID", "Interface/File.blp")
  end
  local create = env.CreateFrame
  env.CreateFrame = function(ftype, name, parent, template)
    if lacks[template] then
      ctl.refused = ctl.refused + 1
      error("CreateFrame: the client has no template " .. template, 2)
    end
    local frame = create(ftype, name, parent, template)
    ctl.made[#ctl.made + 1] = { ftype = ftype, name = name, parent = parent, template = template, frame = frame }
    local makeString, makeTexture = frame.CreateFontString, frame.CreateTexture
    rawset(frame, "CreateFontString", function(self, sname, layer, font)
      local s = makeString(self, sname, layer, font)
      ctl.strings[s], ctl.layers[s] = font, layer
      return s
    end)
    rawset(frame, "CreateTexture", function(self, tname, layer)
      local t = makeTexture(self, tname, layer)
      local setTexture = t.SetTexture
      rawset(t, "SetTexture", function(texture, file) -- the stub keeps the file, but not when it was set
        texture.__calls[#texture.__calls + 1] = { "SetTexture", file }
        return setTexture(texture, file)
      end)
      ctl.layers[t] = layer
      return t
    end)
    return frame
  end
  local ns = loadKit(env)
  ns.db = { settings = { sound = opts.sound ~= false } }
  return { env = env, ctl = ctl, ns = ns, Kit = ns.Kit, parent = env.CreateFrame("Frame", nil, env.UIParent) }
end

-- The atlas a texture was last given, its own size asked for or not, or nil. Corners set for another picture would stay
-- without the client's resetTexCoords, which must therefore be asked for (UI/Blizzard_ItemButton/Mainline/
-- ItemButtonTemplate.lua:84-95 does, where an icon is now a file, now an atlas).
local last
local function atlasOf(texture)
  local args = last(texture, "SetAtlas")
  if not args then return nil end
  for _, call in ipairs(texture.__calls) do
    if call[1] == "SetAtlas" then args.final = true elseif call[1] == "SetTexture" then args.final = false end
  end
  T.eq(args.final, true, "no file drawn over it")
  T.eq(args[3], nil, "the client's own filter")
  T.eq(args[4], true, "SetAtlas resets the corners")
  return args[1], args[2]
end

-- The arguments of the last recorded call of a method the stub only records, or nil.
function last(widget, method)
  for i = #widget.__calls, 1, -1 do
    if widget.__calls[i][1] == method then return { select(2, unpack(widget.__calls[i])) } end
  end
end

-- The mouse over a frame, and away from it.
local function enter(frame) frame:GetScript("OnEnter")(frame) end
local function leave(frame) frame:GetScript("OnLeave")(frame) end

local function madeWith(c, template)
  local found = {}
  for _, m in ipairs(c.ctl.made) do if m.template == template then found[#found + 1] = m end end
  return found
end

-- What our tooltip says since it got its owner: { "title: text", "error: text", ... }, the helpers called, and whether it is
-- shown, whose it is and where.
local HELPERS = { GameTooltip_SetTitle = "title: ", GameTooltip_AddNormalLine = "normal: ", GameTooltip_AddErrorLine = "error: ",
  GameTooltip_AddHighlightLine = "highlight: " }
local function tooltip(c)
  local made = madeWith(c, "GameTooltipTemplate")
  T.eq(#made, 1, "one tooltip for all")
  local tip, says, owner, anchor = made[1].frame, {}, nil, nil
  for _, call in ipairs(tip.__calls) do
    if call[1] == "ClearLines" or call[1] == "GameTooltip_SetTitle" then says = {} end -- SharedTooltipTemplates.lua:128-131
    if call[1] == "SetOwner" then says, owner, anchor = {}, call[2], call[3]
    elseif call[1] == "GameTooltip_ShowProgressBar" then says[#says + 1] = "bar: " .. table.concat(call, " ", 2)
    elseif HELPERS[call[1]] then says[#says + 1] = HELPERS[call[1]] .. call[2] end
  end
  return says, tip:IsShown(), owner, anchor
end

-- Our tooltip is up beside this owner and says exactly these lines.
local function showsTip(c, owner, lines, msg)
  local says, shown, whose, anchor = tooltip(c)
  T.deepEq(says, lines, msg)
  T.eq(shown, true, msg)
  T.eq(whose, owner, msg)
  T.eq(anchor, "ANCHOR_RIGHT", msg)
end
local function noTip(c, msg) T.eq(select(2, tooltip(c)), false, msg) end

T.describe("Asking the client what it has (ui-style.md Rule 7)", function()
  T.it("knows templates, atlases and files, and asks once for each", function()
    local c = client({ lacks = { "NoTemplate", "no-atlas", 990001 } })
    for _ = 1, 3 do
      T.eq(c.Kit.HasTemplate("UIPanelButtonTemplate"), true)
      T.eq(c.Kit.HasTemplate("NoTemplate"), false)
      T.eq(c.Kit.HasAtlas("common-coinbox-left"), true)
      T.eq(c.Kit.HasAtlas("no-atlas"), false)
      T.eq(c.Kit.HasFile(132877), true)
      T.eq(c.Kit.HasFile(990001), false)
    end
    T.deepEq(c.ctl.asked, { UIPanelButtonTemplate = 1, NoTemplate = 1, ["common-coinbox-left"] = 1, ["no-atlas"] = 1,
      [132877] = 1, [990001] = 1 })
  end)

  T.it("keeps a template and an atlas of the same name apart", function()
    local c = client()
    c.ctl.api("C_Texture.GetAtlasInfo", function() end)
    T.eq(c.Kit.HasTemplate("Same"), true)
    T.eq(c.Kit.HasAtlas("Same"), false)
  end)

  T.it("makes a frame of a template, or none when the client says no or refuses it", function()
    local c = client({ lacks = { "NoTemplate" } })
    local list = c.Kit.Make("Frame", "AAQTestList", c.parent, "WowScrollBoxList")
    T.eq(list, c.env.AAQTestList)
    T.eq(list:GetParent(), c.parent)
    T.eq(#madeWith(c, "WowScrollBoxList"), 1)
    T.eq(c.Kit.Make("Frame", nil, c.parent, "NoTemplate"), nil)
    T.eq(c.ctl.refused, 0, "not asked for a frame it has said it lacks")
    c = client({ lacks = { "NoTemplate" }, mute = true })
    T.eq(c.Kit.Make("Frame", nil, c.parent, "NoTemplate"), nil)
    T.eq(c.ctl.refused, 1)
  end)

  T.it("takes a file without a name for a missing one", function()
    local c = client()
    c.ctl.api("C_Texture.GetFilenameFromFileDataID", function() return "" end)
    T.eq(c.Kit.HasFile(132877), false)
  end)

  T.it("takes a client that cannot say for one that has it", function()
    local none = client({ mute = true })
    local failing = client()
    for _, path in ipairs({ "C_XMLUtil.GetTemplateInfo", "C_Texture.GetAtlasInfo", "C_Texture.GetFilenameFromFileDataID" }) do
      failing.ctl.api(path, function() error("the probe failed") end)
    end
    for what, c in pairs({ ["no probe"] = none, ["a probe that fails"] = failing }) do
      T.eq(c.Kit.HasTemplate("NoTemplate"), true, what)
      T.eq(c.Kit.HasAtlas("no-atlas"), true, what)
      T.eq(c.Kit.HasFile(990001), true, what)
    end
  end)
end)

T.describe("Kit.Atlas", function()
  T.it("draws the atlas when the client has it, at the atlas's own size when asked to", function()
    local c = client()
    local texture = c.parent:CreateTexture()
    T.eq(c.Kit.Atlas(texture, "common-coinbox-left", WHITE_FRAME, true), true)
    T.deepEq({ atlasOf(texture) }, { "common-coinbox-left", true })
    c.Kit.Atlas(texture, "common-coinbox-right", WHITE_FRAME)
    T.deepEq({ atlasOf(texture) }, { "common-coinbox-right", false })
  end)

  T.it("draws the older Blizzard file, whole, when it lacks the atlas", function()
    local c = client({ lacks = { "no-atlas" } })
    local texture = c.parent:CreateTexture()
    T.eq(c.Kit.Atlas(texture, "no-atlas", WHITE_FRAME, true), false)
    T.eq(texture:GetTexture(), WHITE_FRAME)
    T.eq(last(texture, "SetAtlas"), nil)
    T.deepEq(last(texture, "SetTexCoord"), { 0, 1, 0, 1 }, "corners set for another picture do not stay")
  end)
end)

T.describe("Kit.Sound (Rule 5: every sound behind the one Sounds setting)", function()
  T.it("plays a kit while the setting is on, and follows it at once", function()
    local c = client()
    c.Kit.Sound(852)
    c.ns.db.settings.sound = false
    c.Kit.Sound(840)
    c.ns.db.settings.sound = true
    c.Kit.Sound(839)
    T.deepEq(c.ctl.sounds, { 852, 839 })
  end)

  T.it("is silent, and raises nothing, without settings it can read", function()
    local c = client()
    for _, db in ipairs({ {}, { settings = "damaged" }, { settings = { sound = 1 } }, "none" }) do
      c.ns.db = db ~= "none" and db or nil
      c.Kit.Sound(852)
    end
    T.deepEq(c.ctl.sounds, {})
  end)

  -- docs/design/living-barrel.md section 4: a newer addon's save "holds that addon's shape", so what its settings.sound means
  -- is not known here, and Options offers no way to change it.
  T.it("is silent under an account save of a newer addon, whatever it holds, and not under a character's", function()
    local c = client()
    c.ns.dbReport, c.ns.charDBReport = { future = true }, { future = false }
    c.Kit.Sound(852)
    T.deepEq(c.ctl.sounds, {})
    c.ns.dbReport, c.ns.charDBReport = { future = false }, { future = true }
    c.Kit.Sound(840)
    T.deepEq(c.ctl.sounds, { 840 }, "the account's save is ours, and it is read as always")
  end)
end)

T.describe("Quality", function()
  -- Enum.ItemQuality 1 to 5, with the game's own colours (docs/research/wow-progression-systems.md:10).
  local HEX = { "ffffff", "1eff00", "0070dd", "a335ee", "ff8000" }
  local WORDS = { "Common", "Uncommon", "Rare", "Epic", "Legendary" }

  local function hexOf(r, g, b) return ("%02x%02x%02x"):format(r * 255 + 0.5, g * 255 + 0.5, b * 255 + 0.5) end

  T.it("has the client's colour and a word for each tier", function()
    local c = client()
    for q = 1, 5 do
      T.eq(hexOf(c.Kit.QualityColor(q)), HEX[q])
      T.eq(select("#", c.Kit.QualityColor(q)), 3, "a fourth value would be an alpha to SetTextColor")
      T.eq(c.Kit.QualityWord(q), WORDS[q])
    end
  end)

  T.it("follows the player's own colours, also when they change", function()
    local c = client()
    local mine = { r = 0.25, g = 0.5, b = 0.75 }
    c.ctl.api("ColorManager.GetColorDataForItemQuality", function() return mine end)
    T.deepEq({ c.Kit.QualityColor(3) }, { 0.25, 0.5, 0.75 })
    mine = { r = 1, g = 0, b = 0.5 }
    T.deepEq({ c.Kit.QualityColor(3) }, { 1, 0, 0.5 })
  end)

  T.it("asks ITEM_QUALITY_COLORS without the ColorManager, and leaves a text untinted without either", function()
    local c = client()
    c.env.ColorManager = nil
    T.deepEq({ c.Kit.QualityColor(3) }, { 1, 1, 1 })
    c.env.ITEM_QUALITY_COLORS = { [3] = { r = 0, g = 0.5, b = 1 } }
    T.deepEq({ c.Kit.QualityColor(3) }, { 0, 0.5, 1 })
    T.deepEq({ c.Kit.QualityColor(nil) }, { 1, 1, 1 }, "a find has no quality of ours")
  end)
end)

T.describe("Kit.Weight, Kit.Number and Kit.Ago", function()
  T.it("reads hundredths of a pound, with the badge of a rolled weight (gdd.md:470)", function()
    local c = client()
    for w, text in pairs({ [5] = "0.05 lb", [99] = "0.99 lb", [100] = "1.00 lb", [124] = "1.24 lb", [6435] = "64.35 lb" }) do
      T.eq(c.Kit.Weight(w), text .. " (rolled)")
      T.eq(c.Kit.Weight(w, true), text, "for a window that draws its own tag")
    end
  end)

  T.it("reads a whole number with the client's own separator, past what a C integer holds too", function()
    local c = client()
    for n, text in pairs({ [0] = "0", [999] = "999", [1000] = "1,000", [12340] = "12,340", [5000000000] = "5,000,000,000" }) do
      T.eq(c.Kit.Number(n), text)
    end
    c.env.LARGE_NUMBER_SEPERATOR = "."
    T.eq(c.Kit.Number(12340), "12.340")
  end)

  T.it("reads seconds as whole minutes, hours or days", function()
    local c = client()
    for sec, text in pairs({ [0] = "under 1 min", [59] = "under 1 min", [60] = "1 min", [779] = "12 min", [3599] = "59 min",
      [3600] = "1 h", [86399] = "23 h", [86400] = "24 h", [172799] = "47 h", [172800] = "2 d", [864000] = "10 d" }) do
      T.eq(c.Kit.Ago(sec), text, sec .. " s")
    end
  end)
end)

T.describe("Kit.Tooltip", function()
  T.it("shows our own tooltip beside its owner while the mouse is over it", function()
    local c = client()
    local owner = c.env.CreateFrame("Frame", nil, c.parent)
    c.Kit.Tooltip(owner, function(tip) c.env.GameTooltip_SetTitle(tip, "Reserve") end)
    T.eq(#madeWith(c, "GameTooltipTemplate"), 0, "none before it is needed")
    T.deepEq(last(owner, "EnableMouse"), { true }, "a plain frame feels no mouse")
    enter(owner)
    showsTip(c, owner, { "title: Reserve" })
    local made = madeWith(c, "GameTooltipTemplate")[1]
    T.eq(made.name, "AzerothAquariumTooltip")
    T.eq(made.parent, c.env.UIParent)
    leave(owner)
    noTip(c)
  end)

  T.it("fills it anew each time, shares it, and gives a second fill the first one's place", function()
    local c = client()
    local a, b = c.env.CreateFrame("Frame", nil, c.parent), c.env.CreateFrame("Frame", nil, c.parent)
    local fish = 3
    c.Kit.Tooltip(a, function(tip) c.env.GameTooltip_AddNormalLine(tip, fish .. " fish") end)
    c.Kit.Tooltip(b, function(tip) c.env.GameTooltip_AddNormalLine(tip, "old") end)
    c.Kit.Tooltip(b, function(tip) c.env.GameTooltip_AddNormalLine(tip, "new") end)
    enter(a)
    leave(a)
    fish = 4
    enter(a)
    showsTip(c, a, { "normal: 4 fish" })
    enter(b)
    leave(a)
    showsTip(c, b, { "normal: new" }, "a late leave closes nobody else's")
  end)

  T.it("stays away when the fill has nothing to say, and goes when its owner is hidden", function()
    local c = client()
    local owner, quiet = c.env.CreateFrame("Frame", nil, c.parent), true
    c.Kit.Tooltip(owner, function(tip)
      if quiet then return false end
      c.env.GameTooltip_SetTitle(tip, "Sweep")
    end)
    enter(owner)
    noTip(c)
    quiet = false
    enter(owner)
    showsTip(c, owner, { "title: Sweep" })
    quiet = true
    enter(owner)
    noTip(c, "nor does the last one stay")
    quiet = false
    enter(owner)
    owner:Hide()
    noTip(c)
  end)

  -- So that the tests here can fail: a line that is cleared again is not said.
  T.it("(in these tests, a tooltip says only what no later title or ClearLines took away)", function()
    local c = client()
    local owner = c.env.CreateFrame("Frame", nil, c.parent)
    c.Kit.Tooltip(owner, function(tip)
      c.env.GameTooltip_AddNormalLine(tip, "lost to the title")
      c.env.GameTooltip_SetTitle(tip, "Reserve")
      c.env.GameTooltip_AddNormalLine(tip, "4 fish")
    end)
    enter(owner)
    T.deepEq((tooltip(c)), { "title: Reserve", "normal: 4 fish" })
    c.Kit.Tooltip(owner, function(tip)
      c.env.GameTooltip_SetTitle(tip, "Reserve")
      tip:ClearLines()
    end)
    T.deepEq((tooltip(c)), {})
  end)

  T.it("keeps the scripts its owner has", function()
    local c = client()
    local owner, ran = c.env.CreateFrame("Frame", nil, c.parent), {}
    for _, script in ipairs({ "OnEnter", "OnLeave" }) do owner:SetScript(script, function() ran[#ran + 1] = script end) end
    c.Kit.Tooltip(owner, function() end)
    enter(owner)
    leave(owner)
    T.deepEq(ran, { "OnEnter", "OnLeave" })
  end)

  T.it("borrows the game's tooltip when the client lacks the template, and does without when there is none", function()
    local c = client({ lacks = { "GameTooltipTemplate" } })
    local owner = c.env.CreateFrame("Frame", nil, c.parent)
    c.Kit.Tooltip(owner, function(tip) c.env.GameTooltip_SetTitle(tip, "Reserve") end)
    enter(owner)
    leave(owner)
    local game = c.env.CreateFrame("GameTooltip", "GameTooltip", c.env.UIParent)
    rawset(game, "IsOwned", function(self, frame) return last(self, "SetOwner")[1] == frame end)
    enter(owner)
    T.deepEq(last(c.env.GameTooltip, "GameTooltip_SetTitle"), { "Reserve" })
    T.eq(c.env.GameTooltip:IsShown(), true)
    leave(owner)
    T.eq(c.env.GameTooltip:IsShown(), false)
    local a, b = c.Kit.Button(c.parent, "Trip", function() end), c.Kit.Button(c.parent, "Codex", function() end)
    a:SetReason("Not yet")
    b:SetReason("Nothing caught")
    enter(a)
    enter(b)
    leave(a)
    T.eq(c.env.GameTooltip:IsShown(), true, "a late leave closes nobody else's here either")
    game:SetOwner(c.parent, "ANCHOR_RIGHT") -- another addon's frame takes it
    leave(b)
    T.eq(game:IsShown(), true, "nor one that is Blizzard's again")
    enter(a)
    game:SetOwner(c.parent, "ANCHOR_RIGHT")
    a:SetReason("Later")
    T.eq(last(game, "SetOwner")[1], c.parent, "nor does a new reason take it back")
    T.eq(game:IsShown(), true)
    a:SetReason(nil)
    game:Hide()
    enter(a)
    a:SetReason("Still not")
    T.deepEq(last(game, "GameTooltip_AddErrorLine"), { "Still not" }, "one that hid with nothing to say is free")
    game:SetOwner(c.parent, "ANCHOR_RIGHT")
    enter(c.Kit.Button(c.parent, "Sweep", function() end))
    T.eq(last(game, "SetOwner")[1], c.parent, "a button with nothing to say does not touch it")
    T.eq(game:IsShown(), true)
  end)

  -- The mouse can enter the next owner before the last one hears that it left.
  T.it("takes the last owner's words away when the next one has none, in the game's tooltip as in our own", function()
    for what, lacks in pairs({ ["our own"] = {}, ["the game's"] = { "GameTooltipTemplate" } }) do
      local c = client({ lacks = lacks })
      local game = c.env.CreateFrame("GameTooltip", "GameTooltip", c.env.UIParent)
      rawset(game, "IsOwned", function(self, frame) return last(self, "SetOwner")[1] == frame end)
      local a, quiet = c.Kit.Button(c.parent, "Sweep", function() end), c.Kit.Button(c.parent, "Codex", function() end)
      a:SetReason("The floor is empty")
      enter(a)
      local tip = c.env.AzerothAquariumTooltip or game
      T.eq(tip:IsShown(), true, what)
      enter(quiet)
      T.eq(tip:IsShown(), false, what)
      leave(a)
      T.eq(tip:IsShown(), false, what)
    end
  end)
end)

-- For what the mouse can be over without a frame of its own under it, such as a fish.
T.describe("Kit.Tip", function()
  T.it("shows what it is given beside its owner at once, says it anew, and takes it away, all without the mouse's scripts", function()
    local c = client()
    local spot = c.env.CreateFrame("Frame", nil, c.parent)
    c.Kit.Tip(spot, function(tip) c.env.GameTooltip_SetTitle(tip, "Bream") end)
    showsTip(c, spot, { "title: Bream" })
    c.Kit.Tip(spot, function(tip) c.env.GameTooltip_SetTitle(tip, "Eel") end)
    showsTip(c, spot, { "title: Eel" })
    c.Kit.Tip(spot)
    noTip(c)
    T.eq(spot:GetScript("OnEnter"), nil, "the owner feels no mouse")
    T.eq(last(spot, "EnableMouse"), nil)
  end)

  T.it("leaves the tooltip to whoever has it since", function()
    local c = client()
    local spot, owner = c.env.CreateFrame("Frame", nil, c.parent), c.env.CreateFrame("Frame", nil, c.parent)
    c.Kit.Tooltip(owner, function(tip) c.env.GameTooltip_SetTitle(tip, "Reserve") end)
    c.Kit.Tip(spot, function(tip) c.env.GameTooltip_SetTitle(tip, "Bream") end)
    enter(owner)
    c.Kit.Tip(spot)
    showsTip(c, owner, { "title: Reserve" })
    -- The game's own tooltip, which Blizzard or another addon has taken.
    c = client({ lacks = { "GameTooltipTemplate" } })
    local game = c.env.CreateFrame("GameTooltip", "GameTooltip", c.env.UIParent)
    rawset(game, "IsOwned", function(self, frame) return last(self, "SetOwner")[1] == frame end)
    game:Hide()
    local function bream(tip) c.env.GameTooltip_SetTitle(tip, "Bream") end
    c.Kit.Tip(c.parent, bream)
    game:SetOwner(c.env.UIParent, "ANCHOR_RIGHT")
    c.Kit.Tip(c.parent, bream)
    T.eq(last(game, "SetOwner")[1], c.env.UIParent, "saying it anew does not take it back")
    c.Kit.Tip(c.parent)
    T.eq(game:IsShown(), true)
  end)
end)

T.describe("Kit.FavorLines (Tide's Favor, on hover only)", function()
  local function says(c, rows)
    local owner = c.env.CreateFrame("Frame", nil, c.parent)
    c.Kit.Tooltip(owner, function(tip) c.Kit.FavorLines(tip, rows) end)
    enter(owner)
    return (tooltip(c))
  end

  T.it("says how many catches a guarantee is away, with a bar when it is the only one", function()
    local c = client()
    for count, lines in pairs({
      [0] = { "highlight: Prize or better within 30 more catches", "bar: 0 30 0 0 / 30" },
      [18] = { "highlight: Prize or better within 12 more catches", "bar: 0 30 18 18 / 30" },
      [29] = { "highlight: Prize or better within 1 more catch", "bar: 0 30 29 29 / 30" },
    }) do
      T.deepEq(says(client(), { { id = "prize", label = "Prize or better", count = count, within = 30 } }), lines)
    end
    T.deepEq(says(c, {}), {})
  end)

  T.it("says several as lines alone: the tooltip holds one bar", function()
    local c = client()
    T.deepEq(says(c, c.ns.Pity.view({ firstSheen = 1, sheen = 40, lunker = 249, legendary = 12 }, nil, 60)), {
      "highlight: Sheen within 260 more catches",
      "highlight: Lunker in home waters within 1 more catch",
      "highlight: Legendary within 4,988 more catches",
    })
  end)

  T.it("puts no bar into the game's own tooltip, whose bars are Blizzard's", function()
    local c = client({ lacks = { "GameTooltipTemplate" } })
    local tip = c.env.CreateFrame("GameTooltip", "GameTooltip", c.env.UIParent)
    c.Kit.Tooltip(c.parent, function(t)
      c.Kit.FavorLines(t, { { id = "prize", label = "Prize or better", count = 12, within = 30 } })
    end)
    enter(c.parent)
    T.deepEq(last(tip, "GameTooltip_AddHighlightLine"), { "Prize or better within 18 more catches" })
    T.eq(last(tip, "GameTooltip_ShowProgressBar"), nil)
  end)

  T.it("still says it on a client without the tooltip's bar", function()
    T.deepEq(says(client({ lacks = { "TooltipProgressBarTemplate" } }),
      { { id = "prize", label = "Prize or better", count = 12, within = 30 } }),
      { "highlight: Prize or better within 18 more catches" })
  end)
end)

T.describe("Kit.Button", function()
  -- A button that counts its clicks, and what the game heard of them.
  local function button(c)
    local clicks, presence = {}, {}
    c.ns.Away.Presence = function(kind) presence[#presence + 1] = kind end
    local b = c.Kit.Button(c.parent, "Feed all", function(...) clicks[#clicks + 1] = { ... } end)
    return b, clicks, presence
  end

  T.it("is Blizzard's panel button, 22 px high, with its text", function()
    local c = client()
    local b = button(c)
    local made = madeWith(c, "UIPanelButtonTemplate")[1]
    T.eq(made.frame, b)
    T.eq(made.ftype, "Button")
    T.eq(made.parent, c.parent)
    T.eq(b:GetHeight(), 22)
    T.eq(b:GetText(), "Feed all")
  end)

  T.it("clicks with sound 852, as presence, and runs the click with the client's arguments", function()
    local c = client()
    local b, clicks, presence = button(c)
    b:Click()
    T.eq(#clicks, 1)
    T.eq(clicks[1][1], b)
    T.deepEq({ clicks[1][2], clicks[1][3] }, { "LeftButton", false })
    T.deepEq(c.ctl.sounds, { 852 })
    T.deepEq(presence, { "click" })
  end)

  T.it("clicks without a sound when muted", function()
    local c = client({ sound = false })
    local b, clicks = button(c)
    b:Click()
    T.eq(#clicks, 1)
    T.deepEq(c.ctl.sounds, {})
  end)

  T.it("leaves the game's own tooltip alone, which the template would use", function()
    local c = client()
    local game = c.env.CreateFrame("GameTooltip", "GameTooltip", c.env.UIParent)
    local b = button(c)
    b.tooltipText = "the template's own field"
    enter(b)
    leave(b)
    T.deepEq(game.__calls, {})
    T.eq(game:IsShown(), true)
  end)

  T.it("does nothing while it has a reason, and says why in its tooltip", function()
    local c = client()
    local b, clicks, presence = button(c)
    b:SetReason("You need 300 Glimmer")
    b:Click()
    T.deepEq({ #clicks, #presence, #c.ctl.sounds }, { 0, 0, 0 })
    T.eq(b:IsEnabled(), false)
    enter(b) -- the stub refuses this on a disabled button that does not ask for the mouse
    showsTip(c, b, { "error: You need 300 Glimmer" })
    leave(b)
    b:SetReason(nil)
    b:Click()
    T.eq(#clicks, 1)
    enter(b)
    noTip(c, "nothing to say")
  end)

  T.it("adds the reason below a tooltip of its own", function()
    local c = client()
    local b = button(c)
    c.Kit.Tooltip(b, function(tip) c.env.GameTooltip_SetTitle(tip, "Banded Cask") end)
    b:SetReason("Opens at Keeper 4")
    enter(b)
    T.deepEq((tooltip(c)), { "title: Banded Cask", "error: Opens at Keeper 4" })
    c.Kit.Tooltip(b, function(tip) c.env.GameTooltip_SetTitle(tip, "Glass Tank") end)
    T.deepEq((tooltip(c)), { "title: Glass Tank", "error: Opens at Keeper 4" }, "another fill, under the mouse, leaves the reason")
    leave(b)
    enter(b)
    T.deepEq((tooltip(c)), { "title: Glass Tank", "error: Opens at Keeper 4" }, "for good")
  end)

  T.it("changes the tooltip under the mouse when the reason changes, and nobody else's", function()
    local c = client()
    local b, other = button(c), button(c)
    enter(b)
    b:SetReason("The tank is fed")
    showsTip(c, b, { "error: The tank is fed" })
    other:SetReason("The floor is empty")
    T.deepEq((tooltip(c)), { "error: The tank is fed" })
    b:SetReason(nil)
    noTip(c)
    leave(b)
    b:SetReason("The tank is fed")
    noTip(c, "the mouse is gone")
  end)

  T.it("is rebuilt from the files of Blizzard's own button when the client lacks the template", function()
    local c = client({ lacks = { "UIPanelButtonTemplate" } })
    local create, highlight, enabled = c.env.CreateFrame, c.parent:CreateTexture(), true
    c.env.CreateFrame = function(...) -- as the client answers for a button of ours
      local frame = create(...)
      rawset(frame, "GetHighlightTexture", function() return highlight end)
      rawset(frame, "IsEnabled", function() return enabled end)
      return frame
    end
    local b, clicks = button(c)
    T.deepEq({ b:GetWidth(), b:GetHeight() }, { 40, 22 }, "SecureUIPanelTemplates.xml:44")
    -- Its ends stay 12 wide whatever the button's width; only the middle stretches (:47-69).
    for _, end_ in ipairs({ { "Left", 0, 0.09375 }, { "Right", 0.53125, 0.625 } }) do
      local piece = b[end_[1]]
      T.deepEq({ piece:GetSize() }, { 12, 22 }, end_[1])
      T.deepEq(piece.__points, { { "TOP" .. end_[1]:upper() }, { "BOTTOM" .. end_[1]:upper() } })
      T.deepEq(last(piece, "SetTexCoord"), { end_[2], end_[3], 0, 0.6875 }, end_[1])
    end
    T.deepEq(last(b.Middle, "SetTexCoord"), { 0.09375, 0.53125, 0, 0.6875 })
    local first, second = unpack(b.Middle.__points)
    T.deepEq({ first[1], first[3], second[1], second[3] }, { "TOPLEFT", "TOPRIGHT", "BOTTOMRIGHT", "BOTTOMLEFT" })
    T.eq(first[2], b.Left)
    T.eq(second[2], b.Right)
    local function wears(state, msg)
      for _, piece in ipairs({ "Left", "Middle", "Right" }) do
        T.eq(b[piece]:GetTexture(), "Interface\\Buttons\\UI-Panel-Button-" .. state, msg .. ": " .. piece)
        T.eq(c.ctl.layers[b[piece]], "BACKGROUND")
      end
    end
    local function run(script) b:GetScript(script)(b) end
    wears("Up", "at first")
    run("OnMouseDown")
    wears("Down", "pressed")
    run("OnMouseUp")
    wears("Up", "let go")
    run("OnMouseDown")
    run("OnShow")
    wears("Up", "hidden while it was pressed")
    enabled = false
    run("OnDisable")
    wears("Disabled", "disabled")
    for _, script in ipairs({ "OnMouseDown", "OnMouseUp", "OnShow" }) do
      run(script)
      wears("Disabled", script)
    end
    enabled = true
    run("OnEnable")
    wears("Up", "enabled again")
    T.deepEq(last(b, "SetHighlightTexture"), { "Interface\\Buttons\\UI-Panel-Button-Highlight", "ADD" })
    T.deepEq(last(highlight, "SetTexCoord"), { 0, 0.625, 0, 0.6875 }, "SharedUIPanelTemplates.xml:3-5")
    T.deepEq(last(b, "SetNormalFontObject"), { "GameFontNormal" })
    T.deepEq(last(b, "SetHighlightFontObject"), { "GameFontHighlight" })
    T.deepEq(last(b, "SetDisabledFontObject"), { "GameFontDisable" })
    T.eq(b:GetText(), "Feed all")
    b:GetScript("OnClick")(b, "LeftButton", false)
    T.eq(#clicks, 1)
    b:SetReason("The tank is fed")
    T.deepEq(last(b, "SetEnabled"), { false })
    T.deepEq(last(b, "SetMotionScriptsWhileDisabled"), { true })
    enter(b)
    T.deepEq((tooltip(c)), { "error: The tank is fed" })
  end)
end)

T.describe("Kit.CoinBox (ui-style.md row 17)", function()
  T.it("is the bag's coin box: its three pieces, the Glimmer icon and the count in GameFontHighlight", function()
    local c = client()
    local box = c.Kit.CoinBox(c.parent)
    T.eq(box:GetParent(), c.parent)
    T.eq(box:GetHeight(), 17, "ContainerFrame.xml:172")
    T.eq(box:GetWidth(), c.Kit.TUNABLE.coinBoxWidth)
    T.eq(c.Kit.TUNABLE.provisional, true, "no document gives that number")
    for piece, atlas in pairs({ Left = "common-coinbox-left", Right = "common-coinbox-right", Middle = "_common-coinbox-center" }) do
      T.eq(atlasOf(box[piece]), atlas, piece)
    end
    T.eq(box.Icon:GetTexture(), 132877, "owner-forks.md#decided-glimmer-icon-2026-12-07")
    T.deepEq({ box.Icon:GetSize() }, { 16, 16 })
    T.eq(c.ctl.strings[box.Count], "GameFontHighlight")
    T.deepEq(last(box.Count, "SetJustifyH"), { "RIGHT" })
  end)

  T.it("lays its ends at the box's ends, the middle between them, and the count left of the icon", function()
    local c = client()
    local box = c.Kit.CoinBox(c.parent)
    for piece, point in pairs({ Left = "LEFT", Right = "RIGHT" }) do
      T.deepEq({ box[piece]:GetSize() }, { 8, 17 }, "ContainerFrame.xml:176-187")
      T.deepEq(box[piece].__points, { { point } })
    end
    local function anchors(region) -- { point, whose, that one's point, x, y }, the other region by its name in the box
      local list = {}
      for i, p in ipairs(region.__points) do
        local whose
        for _, key in ipairs({ "Left", "Right", "Icon" }) do if p[2] == box[key] then whose = key end end
        list[i] = { p[1], whose, p[3], p[4], p[5] }
      end
      return list
    end
    T.deepEq(anchors(box.Middle), { { "TOPLEFT", "Left", "TOPRIGHT" }, { "BOTTOMRIGHT", "Right", "BOTTOMLEFT" } })
    T.deepEq(anchors(box.Count), { { "RIGHT", "Icon", "LEFT", -2, 0 } }, "quantitySpacing: UIPanelTemplates.xml:1444")
    T.eq(box.Icon.__points[1][1], "RIGHT")
    T.truthy(box.Icon.__points[1][2] < 0, "inside the box")
    for piece, layer in pairs({ Left = "BACKGROUND", Right = "BACKGROUND", Middle = "BACKGROUND", Icon = "ARTWORK",
      Count = "ARTWORK" }) do
      T.eq(c.ctl.layers[box[piece]], layer, piece)
    end
    T.deepEq(last(box.Left, "SetTexelSnappingBias"), { 0 }, "ContainerFrame.lua:3626")
  end)

  T.it("counts with the client's thousands separator", function()
    local c = client()
    local box = c.Kit.CoinBox(c.parent)
    for n, text in pairs({ [0] = "0", [7] = "7", [999] = "999", [1000] = "1,000", [12345] = "12,345", [100000] = "100,000",
      [1234567] = "1,234,567", [3000000000] = "3,000,000,000" }) do
      box:SetAmount(n)
      T.eq(box.Count:GetText(), text)
    end
    c.env.LARGE_NUMBER_SEPERATOR = "%1" -- the client's own spelling; as a pattern it would say something else
    box:SetAmount(1234567)
    T.eq(box.Count:GetText(), "1%1234%1567")
  end)

  T.it("falls back to Blizzard's gold money frame, cut as ThinGoldEdgeTemplate cuts it, piece by piece", function()
    local c = client({ lacks = { "common-coinbox-left", "common-coinbox-right", "_common-coinbox-center" } })
    local box = c.Kit.CoinBox(c.parent)
    for piece, corners in pairs({ Left = { 0.953125, 0.9921875, 0, 0.296875 }, Right = { 0, 0.0546875, 0, 0.296875 },
      Middle = { 0, 0.9921875, 0.3125, 0.609375 } }) do -- UI/Blizzard_UIPanelTemplates/Mainline/UIPanelTemplates.xml:1318-1341
      T.eq(box[piece]:GetTexture(), 525911, piece) -- MoneyFrame.blp
      T.deepEq(last(box[piece], "SetTexCoord"), corners, piece)
    end
    local whole = client().Kit.CoinBox(c.parent)
    T.eq(last(whole.Left, "SetTexCoord"), nil, "an atlas has its own corners")
  end)
end)

T.describe("Kit.Bar (ui-style.md rows 14 and 16)", function()
  T.it("is Blizzard's coloured bar in the colour asked for, empty at first", function()
    local c = client()
    for color, atlas in pairs({ Green = "common-stat-bar-green", Blue = "common-stat-bar-blue" }) do
      local bar = c.Kit.Bar(c.parent, color)
      T.eq(bar:GetParent(), c.parent)
      T.deepEq(last(bar.Fill, "SetAtlas"), { atlas, true })
      T.eq(bar.Fill:IsShown(), false)
    end
  end)

  -- The fill's width over a track of 200 is the share the bar shows.
  local function bar(c)
    local b = c.Kit.Bar(c.parent, "Green")
    b:SetWidth(212)
    return b
  end

  T.it("says its text at once and eases to its share in 0.3 s, in silence", function()
    local c = client()
    local b = bar(c)
    b:Set(0.5, "Keeper 2 · 18 / 92")
    T.eq(b.Text:GetText(), "Keeper 2 · 18 / 92")
    local before = 0
    for _ = 1, 2 do
      b:Update(0.1)
      local width = b.Fill:GetWidth()
      T.truthy(width > before and width < 100, "on its way: " .. width)
      before = width
    end
    b:Update(0.1)
    T.eq(b.Fill:GetWidth(), 100, "there after 0.3 s")
    T.eq(b.Fill:IsShown(), true)
    local drawn = #b.Fill.__calls
    b:Update(0.1)
    T.eq(#b.Fill.__calls, drawn, "and then at rest: nothing is drawn again")
    T.deepEq(c.ctl.sounds, {})
  end)

  T.it("never overshoots, however long a frame takes or whichever way it goes", function()
    local c = client()
    local b = bar(c)
    b:Set(0.5, "")
    b:Update(5)
    T.eq(b.Fill:GetWidth(), 100)
    b:Set(0.1, "")
    b:Update(0.15)
    T.near(b.Fill:GetWidth(), 60, 1e-6, "half way down")
    b:Update(5)
    T.near(b.Fill:GetWidth(), 20, 1e-6)
  end)

  T.it("turns to a new share from where it is", function()
    local c = client()
    local b = bar(c)
    b:Set(1, "")
    b:Update(0.15)
    b:Set(0, "")
    b:Update(0)
    T.near(b.Fill:GetWidth(), 100, 1e-6, "no jump")
    b:Update(0.15)
    T.near(b.Fill:GetWidth(), 50, 1e-6)
  end)

  T.it("arrives in time when it is told the same share again on the way", function()
    local c = client()
    local b = bar(c)
    for i = 1, 3 do
      b:Set(0.5, "tick " .. i)
      b:Update(0.1)
    end
    T.eq(b.Fill:GetWidth(), 100)
    T.eq(b.Text:GetText(), "tick 3")
  end)

  T.it("keeps a share outside 0 to 1 at its ends", function()
    local c = client()
    local b = bar(c)
    b:Set(7, "")
    b:Update(0.3)
    b:Set(0.5, "")
    b:Update(0.15)
    T.near(b.Fill:GetWidth(), 150, 1e-6, "from 1, not from 7")
    b:Set(-7, "")
    b:Update(0.3)
    b:Set(0.5, "")
    b:Update(0.15)
    T.near(b.Fill:GetWidth(), 50, 1e-6, "from 0, not from -7")
  end)

  T.it("falls back to a status bar on Blizzard's plain bar file, in the client's own green and blue, which no player changes", function()
    for _, lacks in ipairs({ { "ColoredProgressBarTemplate" }, { "common-stat-bar-green", "common-stat-bar-blue" },
      { "common-stat-bar-BG" }, { "common-stat-bar-Mask" } }) do
      T.eq(client({ lacks = lacks }).Kit.Bar(nil, "Green"):GetObjectType(), "StatusBar", lacks[1])
    end
    T.eq(client({ lacks = { "common-stat-bar-green" } }).Kit.Bar(nil, "Blue"):GetObjectType(), "Frame", "it has the blue one")
    local c = client({ lacks = { "ColoredProgressBarTemplate" } })
    T.eq(last(c.Kit.Bar(c.parent, "Green"), "SetStatusBarColor"), nil, "without them it is untinted")
    c.env.UNCOMMON_GREEN_COLOR, c.env.RARE_BLUE_COLOR = c.env.CreateColor(0.125, 1, 0), c.env.CreateColor(0, 0.5, 0.875)
    for color, rgb in pairs({ Green = { 0.125, 1, 0 }, Blue = { 0, 0.5, 0.875 } }) do
      local b = c.Kit.Bar(c.parent, color)
      T.deepEq({ b:GetSize() }, { 67, 29 }, "ColoredProgressBar.xml:6")
      T.deepEq(last(b, "SetStatusBarTexture"), { "Interface\\TargetingFrame\\UI-StatusBar" })
      T.deepEq(last(b, "SetStatusBarColor"), rgb)
      T.deepEq(last(b, "SetMinMaxValues"), { 0, 1 })
      T.deepEq(last(b, "SetValue"), { 0 })
      T.eq(c.ctl.strings[b.Text], "GameFontHighlight")
      T.eq(c.ctl.layers[b.Text], "OVERLAY", "over the bar")
      T.deepEq(b.Text.__points, { { "LEFT" }, { "RIGHT" } }, "as the template's, so a text too long for the bar ends in dots")
      T.deepEq(last(b.Text, "SetWordWrap"), { false })
      b:Set(0.5, "Rested 4.0 h")
      T.eq(b.Text:GetText(), "Rested 4.0 h")
      b:Update(0.3)
      T.deepEq(last(b, "SetValue"), { 0.5 })
    end
  end)
end)

T.describe("Kit.Icon (ui-style.md row 32)", function()
  local FISH = 990006
  local BORDER = "auctionhouse-itemicon-border-"

  -- Blizzard's round item button, CircularGiantItemButtonTemplate, is 54 wide with a picture of 46, a border of 68 and a mask
  -- 2 inside the picture (UI/Blizzard_ItemButton/Mainline/ItemButtonTemplate.xml:21-49).
  T.it("is the item's icon, cut round as Blizzard's round item button at the size asked for", function()
    local c = client()
    c.ctl.items[FISH] = { instant = { FISH, "", "", "", 990123 } }
    local icon = c.Kit.Icon(c.parent, 27) -- half that button
    T.eq(icon:GetParent(), c.parent)
    T.deepEq({ icon:GetSize() }, { 27, 27 })
    for part, look in pairs({ Icon = { 23, "BORDER" }, IconBorder = { 34, "OVERLAY" } }) do
      T.deepEq({ icon[part]:GetSize() }, { look[1], look[1] }, part)
      T.deepEq(icon[part].__points, { { "CENTER" } }, part)
      T.eq(c.ctl.layers[icon[part]], look[2], part)
    end
    icon:Set(FISH, 3)
    T.eq(icon.Icon:GetTexture(), 990123)
    T.deepEq(last(icon.Icon, "SetTexCoord"), { 0.078125, 0.921875, 0.078125, 0.921875 }, "without the icon's own edge")
    local mask = last(icon.Icon, "AddMaskTexture")[1]
    T.eq(mask:GetObjectType(), "MaskTexture")
    T.eq(mask:GetTexture(), "Interface\\CharacterFrame\\TempPortraitAlphaMask")
    local inset = {}
    for i, p in ipairs(mask.__points) do
      T.eq(p[2], icon.Icon)
      inset[i] = { p[1], p[3], p[4], p[5] }
    end
    T.deepEq(inset, { { "TOPLEFT", "TOPLEFT", 1, -1 }, { "BOTTOMRIGHT", "BOTTOMRIGHT", -1, 1 } })
  end)

  T.it("shows the TOC's fish for a picture that the client lacks, as a window does for its portrait", function()
    local c = client({ lacks = { 990123 } })
    c.ctl.items[FISH] = { instant = { FISH, "", "", "", 990123 } }
    c.ctl.items[FISH + 1] = { instant = { FISH + 1, "", "", "", 990124 } }
    local icon = c.Kit.Icon(c.parent, 37)
    icon:Set(FISH, 3)
    T.eq(icon.Icon:GetTexture(), 133888)
    T.eq(atlasOf(icon.IconBorder), BORDER .. "blue", "still in the item's own border")
    icon:Set(FISH + 1, 3)
    T.eq(icon.Icon:GetTexture(), 990124)
  end)

  T.it("wears the border of its quality, in the border's own colour", function()
    local c = client()
    local icon = c.Kit.Icon(c.parent, 37)
    for q, color in pairs({ [0] = "gray", "white", "green", "blue", "purple", "orange" }) do
      icon:Set(FISH, q)
      T.eq(atlasOf(icon.IconBorder), BORDER .. color)
      T.deepEq(last(icon.IconBorder, "SetVertexColor"), { 1, 1, 1 })
      T.eq(icon.IconBorder:IsShown(), true)
    end
  end)

  T.it("wears no border without a quality, and its border again with one", function()
    local c = client()
    local icon = c.Kit.Icon(c.parent, 37)
    icon:Set(nil, nil)
    T.eq(icon.Icon:GetTexture(), 133888, "the TOC's fish, as Env.itemIcon answers for no item")
    T.eq(icon.IconBorder:IsShown(), false)
    T.eq(last(icon.IconBorder, "SetAtlas"), nil)
    for _, q in ipairs({ 6, 7 }) do -- the client's Artifact and Heirloom: none of ours
      icon:Set(FISH, 2)
      T.eq(icon.IconBorder:IsShown(), true)
      icon:Set(FISH, q)
      T.eq(icon.IconBorder:IsShown(), false)
    end
    icon:Set(FISH, 2)
    icon:Set(FISH, nil)
    T.eq(icon.IconBorder:IsShown(), false)
  end)

  T.it("wears the colour the player chose for a quality", function()
    local c = client()
    c.ctl.api("ColorManager.GetAtlasDataForAuctionHouseItemQuality", function(q)
      if q == 3 then return { atlas = BORDER .. "color", overrideColor = c.env.CreateColor(0.25, 0.5, 0.75) } end
      return { atlas = q == 2 and BORDER .. "green" or nil }
    end)
    local icon = c.Kit.Icon(c.parent, 37)
    icon:Set(FISH, 3)
    T.eq(atlasOf(icon.IconBorder), BORDER .. "color")
    T.deepEq(last(icon.IconBorder, "SetVertexColor"), { 0.25, 0.5, 0.75 })
    icon:Set(FISH, 2)
    T.eq(atlasOf(icon.IconBorder), BORDER .. "green")
    T.deepEq(last(icon.IconBorder, "SetVertexColor"), { 1, 1, 1 }, "and nothing of it stays")
  end)

  T.it("is square on a client that lacks the round mask", function()
    local c = client({ lacks = { 130924 } })
    local icon = c.Kit.Icon(c.parent, 37)
    T.eq(last(icon.Icon, "AddMaskTexture"), nil)
    icon:Set(FISH, 3)
    T.eq(icon.IconBorder:GetTexture(), WHITE_FRAME)
  end)

  T.it("is square on a client that lacks any round border, in Blizzard's white frame and the quality's colour", function()
    for _, lacks in ipairs({ "gray", "white", "green", "blue", "purple", "orange", "color" }) do
      local c = client({ lacks = { BORDER .. lacks } })
      local icon = c.Kit.Icon(c.parent, 37)
      for _, part in ipairs({ "Icon", "IconBorder" }) do
        T.eq(icon[part].__points[1][1], "ALL", part)
        T.eq(icon[part].__points[1][2], icon, part)
      end
      T.eq(last(icon.Icon, "AddMaskTexture"), nil, lacks)
      icon:Set(FISH, 3)
      T.eq(icon.IconBorder:GetTexture(), WHITE_FRAME, lacks)
      T.eq(last(icon.IconBorder, "SetAtlas"), nil, lacks)
      T.deepEq(last(icon.IconBorder, "SetVertexColor"), { c.Kit.QualityColor(3) }, lacks)
      T.eq(icon.IconBorder:IsShown(), true, lacks)
      icon:Set(FISH, nil)
      T.eq(icon.IconBorder:IsShown(), false, lacks)
    end
  end)
end)

T.describe("Kit.Mood (ui-style.md row 30)", function()
  local FACES = { content = { "UI-PetHappiness", "Content" }, making = { "UI-PetNeutral", "Making up" },
    peckish = { "UI-PetNeutral", "Peckish" }, sulking = { "UI-PetMad", "Sulking" } }

  T.it("is Forever's pet face at 24 x 23, with the word in its tooltip", function()
    for mood, look in pairs(FACES) do
      local c = client()
      local face = c.Kit.Mood(c.parent)
      T.eq(face:GetParent(), c.parent)
      T.deepEq({ face:GetSize() }, { 24, 23 })
      face:Set(mood)
      T.eq(atlasOf(face.Face), look[1])
      T.eq(face.Face.__points[1][2], face, "all of it")
      T.eq(c.ctl.layers[face.Face], "BACKGROUND")
      T.eq(face:IsShown(), true)
      enter(face)
      showsTip(c, face, { "title: " .. look[2] })
    end
  end)

  T.it("has its words for a tooltip without the face too", function()
    local Kit = client().Kit
    for mood, word in pairs({ content = "Content", making = "Making up", peckish = "Peckish", sulking = "Sulking" }) do
      T.eq(Kit.MoodWord(mood), word)
    end
  end)

  T.it("says how long the mood lasts when it is told", function()
    local c = client()
    local face = c.Kit.Mood(c.parent)
    face:Set("content", 5400)
    enter(face)
    showsTip(c, face, { "title: Content", "normal: 1 h left" })
    face:Set("peckish", 779)
    showsTip(c, face, { "title: Peckish", "normal: 12 min left" }, "under the mouse it follows")
    face:Set("sulking")
    showsTip(c, face, { "title: Sulking" })
  end)

  T.it("hides for a fish without a mood, such as one in the Reserve", function()
    local c = client()
    local face = c.Kit.Mood(c.parent)
    T.eq(face:IsShown(), false, "until it is told one")
    face:Set("content")
    enter(face)
    face:Set(nil)
    T.eq(face:IsShown(), false)
    noTip(c)
    face:Set("content")
    T.eq(face:IsShown(), true)
  end)

  T.it("falls back to the older sheet of the three faces", function()
    local c = client({ lacks = { "UI-PetHappiness", "UI-PetNeutral", "UI-PetMad" } })
    local face = c.Kit.Mood(c.parent)
    for mood, left in pairs({ content = 0, making = 0.1875, peckish = 0.1875, sulking = 0.375 }) do
      face:Set(mood)
      T.eq(face.Face:GetTexture(), "Interface\\PetPaperDollFrame\\UI-PetHappiness")
      T.deepEq(last(face.Face, "SetTexCoord"), { left, left + 0.1875, 0, 0.359375 }, mood)
    end
  end)
end)

T.describe("Kit.Panel and Kit.Window", function()
  local PORTRAIT = 133741
  -- Both kinds, with the template each inherits and its two sounds (ui-style.md rows 1 and 2).
  local KINDS = {
    panel = { template = "DefaultPanelFlatTemplate", opens = 850, closes = 851,
      make = function(c) return c.Kit.Panel("AAQTestPanel", "Fishing trip", 330, 400) end },
    window = { template = "PortraitFrameTemplate", opens = 839, closes = 840,
      make = function(c) return c.Kit.Window("AAQTestPanel", "Fishing trip", PORTRAIT, 330, 400) end },
  }
  local function each(run) for what, kind in pairs(KINDS) do run(what, kind) end end

  -- A client in combat, where HideUIPanel refuses addons (ui-style.md Rule 1). Every call of the panel manager is counted.
  local function inCombat(opts)
    local c = client(opts)
    c.managed = 0
    for _, name in ipairs({ "ShowUIPanel", "HideUIPanel", "RegisterUIPanel" }) do
      c.env[name] = function() c.managed = c.managed + 1 end
    end
    c.env.InCombatLockdown = function() return true end
    return c
  end

  -- CloseSpecialWindows: Escape hides every shown frame that UISpecialFrames names.
  local function pressEscape(c)
    for _, name in ipairs(c.env.UISpecialFrames) do if c.env[name] then c.env[name]:Hide() end end
  end

  -- The mouse let go of f, and then the client was told to keep no place of its own for it.
  local function letGoOf(f, what)
    local stopped
    for i, call in ipairs(f.__calls) do if call[1] == "StopMovingOrSizing" then stopped = i end end
    T.truthy(stopped, what)
    T.deepEq(f.__calls[stopped + 1], { "SetUserPlaced", false }, what)
  end

  T.it("is Blizzard's frame with its title, on UIParent, at the size asked for, hidden and silent at first", function()
    each(function(what, kind)
      local c = client()
      local f = kind.make(c)
      local made = madeWith(c, kind.template)[1]
      T.eq(made.frame, f, what)
      T.eq(made.ftype, "Frame", what)
      T.eq(made.name, "AAQTestPanel", what)
      T.eq(made.parent, c.env.UIParent, what)
      T.eq(f:GetTitleText():GetText(), "Fishing trip", what)
      T.deepEq({ f:GetSize() }, { 330, 400 }, what)
      T.eq(f:GetNumPoints(), 1, what)
      T.deepEq(last(f, "SetClampedToScreen"), { true }, what)
      T.deepEq(last(f, "SetToplevel"), { true }, what .. ": a click raises it")
      T.deepEq(last(f, "EnableMouse"), { true }, what .. ": a click on it does not reach the world")
      T.eq(f:IsShown(), false, what)
      T.deepEq(c.ctl.sounds, {}, what)
    end)
  end)

  T.it("opens and closes with its own two sounds, however it closes, and in silence when muted", function()
    each(function(what, kind)
      local c, muted = client(), client({ sound = false })
      for _, side in ipairs({ c, muted }) do
        local f = kind.make(side)
        f:Show()
        f.CloseButton:GetScript("OnClick")(f.CloseButton)
        T.eq(f:IsShown(), false, what .. ": the close button")
        f:Show()
        pressEscape(side)
        T.eq(f:IsShown(), false, what .. ": Escape")
      end
      T.deepEq(c.ctl.sounds, { kind.opens, kind.closes, kind.opens, kind.closes }, what)
      T.deepEq(muted.ctl.sounds, {}, what)
    end)
  end)

  -- A movie and Alt-Z hide the whole interface, and with it every frame that stays shown: "OnHide is called, but
  -- self:IsShown() is still true" (UI/Blizzard_ChatFrameBase/Mainline/FloatingChatFrame.lua:119). The stub runs neither
  -- script for a parent's sake, so this test does.
  T.it("is silent while the whole interface hides and comes back, for it stays open, and still lets go of the mouse", function()
    each(function(what, kind)
      local c = client()
      local create = c.env.CreateFrame
      c.env.CreateFrame = function(ftype, name, ...)
        local frame = create(ftype, name, ...)
        -- The client's SetShown is a method of its own, which calls no Show or Hide that somebody hooked.
        if name == "AAQTestPanel" then rawset(frame, "SetShown", function(self, shown) rawset(self, "__shown", shown) end) end
        return frame
      end
      local f = kind.make(c)
      f:Show()
      local band = madeWith(c, "PanelDragBarTemplate")[1].frame
      band:GetScript("OnDragStart")(band)
      f:GetScript("OnHide")(f)
      T.truthy(last(f, "StopMovingOrSizing"), what .. ": a drag ends there")
      if f:GetScript("OnShow") then f:GetScript("OnShow")(f) end
      T.deepEq(c.ctl.sounds, { kind.opens }, what)
      f:SetShown(false)
      f:SetShown(false)
      T.deepEq(c.ctl.sounds, { kind.opens, kind.closes }, what .. ": closed once")
      f:SetShown(true)
      T.deepEq(c.ctl.sounds, { kind.opens, kind.closes, kind.opens }, what)
    end)
  end)

  T.it("is one more of the client's special frames, and takes no other's place", function()
    each(function(what, kind)
      local c = client()
      local special = { "SomeBlizzardFrame" }
      c.env.UISpecialFrames = special
      kind.make(c)
      T.eq(c.env.UISpecialFrames, special, what)
      T.deepEq(special, { "SomeBlizzardFrame", "AAQTestPanel" }, what)
    end)
  end)

  T.it("opens and closes in combat without the client's panel manager", function()
    each(function(what, kind)
      local c = inCombat()
      local f = kind.make(c)
      f:Show()
      T.eq(f:IsShown(), true, what)
      f.CloseButton:GetScript("OnClick")(f.CloseButton)
      T.eq(f:IsShown(), false, what)
      f:Show()
      T.eq(f:IsShown(), true, what .. ", again")
      pressEscape(c)
      T.eq(f:IsShown(), false, what)
      T.eq(c.managed, 0, what)
    end)
  end)

  T.it("moves by its title band alone, and stays where it was dropped", function()
    each(function(what, kind)
      local c = client()
      local f = kind.make(c)
      local made = madeWith(c, "PanelDragBarTemplate")
      T.eq(#made, 1, what)
      local band = made[1].frame
      T.eq(made[1].parent, f, what)
      T.deepEq(last(f, "SetMovable"), { true }, what)
      T.eq(#band.__points, 1, what)
      T.eq(band.__points[1][2], f.TitleContainer, what .. ": the band is the title's")
      T.eq(f:GetScript("OnDragStart"), nil, what)
      T.eq(last(f, "RegisterForDrag"), nil, what)
      band:GetScript("OnDragStart")(band)
      T.truthy(last(f, "StartMoving"), what)
      T.eq(last(f, "StopMovingOrSizing"), nil, what)
      band:GetScript("OnDragStop")(band)
      letGoOf(f, what)
      f:ClearAllPoints() -- where the mouse left it
      f:SetPoint("TOPLEFT", 40, -60)
      f:Show()
      f:Hide()
      f:Show()
      T.deepEq(f.__points, { { "TOPLEFT", 40, -60 } }, what .. ": a client that does not say where it is gets it moved no more")
    end)
  end)

  T.it("lets go of the mouse when it is closed in the middle of a drag", function()
    each(function(what, kind)
      local c = client()
      local f = kind.make(c)
      f:Show()
      local band = madeWith(c, "PanelDragBarTemplate")[1].frame
      band:GetScript("OnDragStart")(band)
      pressEscape(c)
      T.truthy(last(f, "StopMovingOrSizing"), what)
      T.deepEq(last(f, "SetUserPlaced"), { false }, what)
    end)
  end)

  T.it("opens in the middle of the screen, whatever place the client's layout cache had for it", function()
    each(function(what, kind)
      local c = client()
      local create = c.env.CreateFrame
      c.env.CreateFrame = function(ftype, name, ...)
        local frame = create(ftype, name, ...)
        if name == "AAQTestPanel" then frame:SetPoint("TOPLEFT", 12, -34) end
        return frame
      end
      T.deepEq(kind.make(c).__points, { { "CENTER" } }, what)
    end)
  end)

  T.it("gives a window its portrait, and the TOC's fish when the client lacks that picture", function()
    T.eq(KINDS.window.make(client()):GetPortrait():GetTexture(), PORTRAIT)
    T.eq(KINDS.window.make(client({ mute = true })):GetPortrait():GetTexture(), PORTRAIT, "a client that cannot say")
    T.eq(KINDS.window.make(client({ lacks = { PORTRAIT } })):GetPortrait():GetTexture(), 133888)
  end)

  T.it("wears a close button like the window's on a panel, which has none", function()
    local c = client()
    local f = KINDS.panel.make(c)
    local made = madeWith(c, "UIPanelCloseButtonNoScripts")
    T.eq(#made, 1)
    T.eq(made[1].frame, f.CloseButton)
    T.deepEq({ f.CloseButton:GetSize() }, { 28, 28 }, "Camelot/SharedUIPanelTemplates.lua:1-5")
    T.deepEq(f.CloseButton.__points, { { "TOPRIGHT", 0, 3 } })
    local other = client()
    KINDS.window.make(other)
    T.eq(#madeWith(other, "UIPanelCloseButtonNoScripts"), 0, "a window has its template's own")
  end)

  T.it("lays an older close button over the frame's metal border too", function()
    local c = client({ lacks = { "UIPanelCloseButtonNoScripts" } })
    local f = KINDS.panel.make(c)
    T.eq(f.CloseButton:GetFrameLevel(), 510, "the title's level, and the template's own button's: the border is at 500")
  end)

  T.it("falls back to the classic dialog box, which does all of this too", function()
    each(function(what, kind)
      local c = inCombat({ lacks = { kind.template } })
      local f = kind.make(c)
      T.eq(madeWith(c, "BackdropTemplate")[1].frame, f, what)
      local backdrop = last(f, "SetBackdrop")[1]
      T.eq(backdrop.edgeFile, "Interface\\DialogFrame\\UI-DialogBox-Border", what)
      T.eq(backdrop.bgFile, "Interface\\DialogFrame\\UI-DialogBox-Background-Dark", what)
      T.eq(f:GetTitleText():GetText(), "Fishing trip", what)
      T.eq(c.ctl.strings[f:GetTitleText()], "GameFontNormal", what)
      T.eq(c.ctl.layers[f:GetTitleText()], "OVERLAY", what)
      T.deepEq(f:GetTitleText().__points, { { "CENTER" } }, what)
      T.eq(f.TitleContainer:GetHeight(), 20, what .. ": as high as the template's (SharedUIPanelTemplates.xml:487-492)")
      local left, right = unpack(f.TitleContainer.__points)
      T.deepEq({ left[1], right[1] }, { "TOPLEFT", "TOPRIGHT" }, what)
      T.truthy(left[2] > 0 and right[2] < 0 and left[3] < 0 and right[3] == left[3], what .. ": inside the box's edge")
      f:SetTitle("Residents")
      T.eq(f:GetTitleText():GetText(), "Residents", what)
      f:SetPortraitToAsset(PORTRAIT) -- it has no place for one
      T.deepEq(c.env.UISpecialFrames, { "AAQTestPanel" }, what)
      f:Show()
      f.CloseButton:GetScript("OnClick")(f.CloseButton)
      T.eq(f:IsShown(), false, what)
      T.eq(c.managed, 0, what)
      T.deepEq(c.ctl.sounds, { kind.opens, kind.closes }, what)
      local band = madeWith(c, "PanelDragBarTemplate")[1].frame
      T.eq(band.__points[1][2], f.TitleContainer, what)
    end)
  end)

  T.it("still opens, moves and closes on a client that lacks every template it asks for", function()
    each(function(what, kind)
      local c = client({ lacks = { kind.template, "BackdropTemplate", "UIPanelCloseButtonNoScripts", "PanelDragBarTemplate" } })
      local f = kind.make(c)
      T.eq(f:GetTitleText():GetText(), "Fishing trip", what)
      T.eq(c.ctl.refused, 0, what .. ": the client said no, so it is not asked for one")
      T.eq(f.Fill:GetTexture(), "Interface\\DialogFrame\\UI-DialogBox-Background-Dark", what .. ": a ground behind the text")
      T.eq(f.Fill.__points[1][2], f, what)
      T.eq(c.ctl.layers[f.Fill], "BACKGROUND", what)
      T.deepEq(last(f.CloseButton, "SetNormalTexture"), { "Interface\\Buttons\\UI-Panel-MinimizeButton-Up" }, what)
      T.deepEq(last(f.CloseButton, "SetPushedTexture"), { "Interface\\Buttons\\UI-Panel-MinimizeButton-Down" }, what)
      T.deepEq(last(f.CloseButton, "SetHighlightTexture"), { "Interface\\Buttons\\UI-Panel-MinimizeButton-Highlight", "ADD" }, what)
      f:Show()
      f.CloseButton:GetScript("OnClick")(f.CloseButton)
      T.eq(f:IsShown(), false, what)
      local band
      for _, m in ipairs(c.ctl.made) do if m.parent == f and m.frame:GetScript("OnDragStart") then band = m.frame end end
      T.deepEq(last(band, "RegisterForDrag"), { "LeftButton" }, what)
      T.eq(band.__points[1][2], f.TitleContainer, what .. ": the title's band here too")
      band:GetScript("OnDragStart")(band)
      T.truthy(last(f, "StartMoving"), what)
      band:GetScript("OnDragStop")(band)
      letGoOf(f, what)
    end)
  end)

  T.it("never takes the keyboard", function()
    each(function(what, kind)
      local c = client()
      kind.make(c):Show()
      for _, m in ipairs(c.ctl.made) do
        for _, method in ipairs({ "EnableKeyboard", "SetPropagateKeyboardInput", "SetAttribute" }) do
          T.eq(last(m.frame, method), nil, what .. " " .. method)
        end
        T.eq(m.frame.__scripts.OnKeyDown, nil, what)
      end
    end)
  end)
end)

-- From here on this client's frames answer GetPoint with point, relativeTo, relativePoint, offsetX and offsetY (ForeverAPI
-- docs/widgets/Frame.md:83) as SetPoint was given them. Returns the title band of each window made after it.
local function follow(env)
  local create, bands = env.CreateFrame, {}
  env.CreateFrame = function(ftype, name, parent, template)
    local frame = create(ftype, name, parent, template)
    if template == "PanelDragBarTemplate" then bands[parent] = frame end
    rawset(frame, "GetPoint", function(self, i)
      local p = self.__points[i]
      if p then return p[1], p[2] or env.UIParent, p[3] or p[1], p[4] or 0, p[5] or 0 end
    end)
    return frame
  end
  return bands
end

-- docs/design/ui-style.md Rule 6: "Drag by the title band, clamp to the screen, save the position on drop".
T.describe("Where the player left a window", function()
  local PANEL, WINDOW = "AzerothAquariumRoster", "AzerothAquariumCodex"
  local KINDS = {
    [PANEL] = function(c) return c.Kit.Panel(PANEL, "Residents", 330, 424) end,
    [WINDOW] = function(c) return c.Kit.Window(WINDOW, "Codex", 133741, 800, 500) end,
  }
  local function each(run) for name, make in pairs(KINDS) do run(name, make) end end

  -- A client with Kit loaded, over these saved places.
  local function kit(places)
    local c = client()
    c.ns.db.settings.places = places or {}
    c.bands = follow(c.env)
    return c
  end

  -- The player drags f by its title band, and the mouse leaves it at this anchor to the screen.
  local function drag(c, f, point, relativePoint, x, y)
    local band = c.bands[f]
    band:GetScript("OnDragStart")(band)
    f:ClearAllPoints()
    f:SetPoint(point, c.env.UIParent, relativePoint, x, y)
    band:GetScript("OnDragStop")(band)
  end

  local function place(point, relativePoint, x, y) return { point = point, relativePoint = relativePoint, x = x, y = y } end

  -- f's one anchor, which is to the screen.
  local function anchorOf(c, f, msg)
    T.eq(f:GetNumPoints(), 1, msg)
    local point, relativeTo, relativePoint, x, y = f:GetPoint(1)
    T.eq(relativeTo, c.env.UIParent, msg)
    return place(point, relativePoint, x, y)
  end

  T.it("is where it opens again, though it has a place of its own to open at, as the card beside the tank", function()
    each(function(name, make)
      local c = kit()
      local f, tank = make(c), c.parent
      local function open()
        f:ClearAllPoints()
        f:SetPoint("TOPLEFT", tank, "TOPRIGHT", 8, 0)
        f:Show()
      end
      open()
      T.eq(f:GetNumPoints(), 1, name)
      T.eq(select(2, f:GetPoint(1)), tank, name .. ": nobody has moved it yet")
      drag(c, f, "BOTTOMLEFT", "LEFT", 41, -60)
      f:Hide()
      open()
      T.deepEq(anchorOf(c, f, name), place("BOTTOMLEFT", "LEFT", 41, -60), name)
      drag(c, f, "TOP", "TOP", 0, -12)
      f:Hide()
      open()
      T.deepEq(anchorOf(c, f, name), place("TOP", "TOP", 0, -12), name .. ": the last one counts")
    end)
  end)

  T.it("is saved when a drag ends, in whole numbers, and at no other time", function()
    each(function(name, make)
      local c = kit()
      local f, places = make(c), c.ns.db.settings.places
      local band = c.bands[f]
      f:Show()
      f:Hide()
      f:Show()
      T.deepEq(places, {}, name .. ": opening and closing save nothing")
      band:GetScript("OnDragStart")(band)
      f:ClearAllPoints()
      f:SetPoint("TOPRIGHT", nil, "RIGHT", -20.4, 100.6)
      T.deepEq(places, {}, name .. ": it is still under the mouse")
      band:GetScript("OnDragStop")(band)
      T.deepEq(places, { [name] = place("TOPRIGHT", "RIGHT", -20, 101) }, name)
      f:ClearAllPoints()
      f:SetPoint("CENTER")
      band:GetScript("OnDragStop")(band)
      T.deepEq(places, { [name] = place("TOPRIGHT", "RIGHT", -20, 101) }, name .. ": no drag was under way")
    end)
  end)

  T.it("is where Escape ends a drag, whatever the mouse does afterwards", function()
    each(function(name, make)
      local c = kit()
      local f, places = make(c), c.ns.db.settings.places
      local band = c.bands[f]
      f:Show()
      band:GetScript("OnDragStart")(band)
      f:ClearAllPoints()
      f:SetPoint("LEFT", c.env.UIParent, "LEFT", 30, 5)
      f:Hide()
      T.deepEq(places, { [name] = place("LEFT", "LEFT", 30, 5) }, name)
      f:ClearAllPoints()
      f:SetPoint("CENTER")
      band:GetScript("OnDragStop")(band)
      T.deepEq(places, { [name] = place("LEFT", "LEFT", 30, 5) }, name .. ": the button comes up later")
    end)
  end)

  -- A login on this account save (none: a new install), with the two windows made and never opened.
  local function login(account, char)
    local env, ctl = W.new()
    local c = { env = env, ctl = ctl, bands = follow(env) }
    c.ns = W.boot(env, { AzerothAquariumDB = account, AzerothAquariumCharDB = char })
    c.Kit, c.windows = c.ns.Kit, {}
    for name, make in pairs(KINDS) do c.windows[name] = make(c) end
    T.deepEq(ctl.errors, {})
    return c
  end

  T.it("is where a later login opens it, from the saved tables alone", function()
    local first = login()
    each(function(name)
      first.windows[name]:Show()
      T.deepEq(anchorOf(first, first.windows[name], name), place("CENTER", "CENTER", 0, 0), name .. ": as ever, until it is moved")
    end)
    drag(first, first.windows[PANEL], "TOPLEFT", "TOPLEFT", 40.5, -60.5)
    local saved = first.env.AzerothAquariumDB
    T.deepEq(saved.settings.places, { [PANEL] = place("TOPLEFT", "TOPLEFT", 41, -60) })
    first.windows[WINDOW]:Hide()
    first.windows[WINDOW]:Show()
    T.deepEq(anchorOf(first, first.windows[WINDOW]), place("CENTER", "CENTER", 0, 0), "nobody moved this one")
    local later = login(first.env.CopyTable(saved))
    each(function(name) later.windows[name]:Show() end)
    T.deepEq(anchorOf(later, later.windows[PANEL]), place("TOPLEFT", "TOPLEFT", 41, -60))
    T.deepEq(anchorOf(later, later.windows[WINDOW]), place("CENTER", "CENTER", 0, 0), "each window has a place of its own")
    T.deepEq(later.env.AzerothAquariumDB.settings, saved.settings, "opening them saves nothing new")
  end)

  -- ns.readOnly: a newer addon wrote one of the two saves. The account's then has a shape that nobody here knows; beside a newer
  -- save of the character it is ours to read, but not to write (Main.lua hands out a copy of it).
  T.it("is kept for the session and written into no save beside a newer addon's, and read from ours alone", function()
    local function account(schema)
      return { schema = schema, settings = { afk = "pause", sound = true, places = { [PANEL] = place("TOP", "TOP", 7, -8) } } }
    end
    for what, case in pairs({
      ["the account's"] = { saves = { account(99), nil }, opens = place("CENTER", "CENTER", 0, 0) },
      ["the character's"] = { saves = { account(5), { schema = 99 } }, opens = place("TOP", "TOP", 7, -8) },
    }) do
      local found = W.new().CopyTable(case.saves[1])
      local c = login(case.saves[1], case.saves[2])
      T.eq(c.ns.readOnly, true, what)
      local f = c.windows[PANEL]
      f:Show()
      T.deepEq(anchorOf(c, f, what), case.opens, what)
      drag(c, f, "LEFT", "LEFT", 90, 15)
      f:Hide()
      f:ClearAllPoints()
      f:SetPoint("CENTER")
      f:Show()
      T.deepEq(anchorOf(c, f, what), place("LEFT", "LEFT", 90, 15), what .. ": this session keeps it")
      T.eq(c.env.AzerothAquariumDB, case.saves[1], what)
      T.deepEq(case.saves[1], found, what .. ": nothing is written")
      T.deepEq(c.ns.db.settings.places, found.settings.places, what .. ": nor into the copy that is in use")
      T.deepEq(c.ctl.errors, {}, what)
    end
  end)

  T.it("is dropped at login when the save is damaged there, and the window opens as if nobody had moved it", function()
    local c = login({ schema = 5, settings = { places = { [PANEL] = place("TOP", "TOP", 0.5, -8), [WINDOW] = place("TOP", "TOP", 7, -8) } } })
    each(function(name) c.windows[name]:Show() end)
    T.deepEq(anchorOf(c, c.windows[PANEL]), place("CENTER", "CENTER", 0, 0))
    T.deepEq(anchorOf(c, c.windows[WINDOW]), place("TOP", "TOP", 7, -8), "the one beside it is sound")
  end)

  -- Where the client draws f on a screen of this size, from the left and from below: by its anchor, and moved onto the screen when
  -- it is clamped there, as Blizzard's menus end, which are anchored first and then clamped (UI/Blizzard_Menu/Menu.lua:1562-1567,
  -- 11_0_0_MenuImplementationGuide.lua:356).
  local function drawnAt(f, width, height)
    local point, _, relativePoint, x, y = f:GetPoint(1)
    local function along(low, high, size, own, off)
      local function share(anchor) return anchor:find(low) and 0 or anchor:find(high) and 1 or 0.5 end
      local at = share(relativePoint) * size + off - share(point) * own
      return last(f, "SetClampedToScreen")[1] and math.max(0, math.min(size - own, at)) or at
    end
    return { along("LEFT", "RIGHT", width, f:GetWidth(), x), along("BOTTOM", "TOP", height, f:GetHeight(), y) }
  end

  T.it("is on the screen after a change of resolution too, and is still there when the old one comes back", function()
    local c = kit({ [PANEL] = place("TOPLEFT", "TOPLEFT", 1500, -640) }) -- 330 x 424, in the lower right of a large screen
    local f = KINDS[PANEL](c)
    f:Show()
    T.deepEq(drawnAt(f, 1920, 1080), { 1500, 16 })
    T.deepEq(drawnAt(f, 1024, 768), { 694, 0 }, "in the corner of a small one")
    f:Hide()
    f:Show()
    T.deepEq(drawnAt(f, 1920, 1080), { 1500, 16 })
    T.deepEq(c.ns.db.settings.places, { [PANEL] = place("TOPLEFT", "TOPLEFT", 1500, -640) }, "nobody dragged it")
  end)

  -- Core/SavedData.lua keeps the places of the windows that it knows by name, and drops any other at the next login.
  T.it("lasts for the session alone when the save does not know the window", function()
    local c = kit()
    local f = c.Kit.Panel("AAQTestPanel", "Fishing trip", 330, 400)
    f:Show()
    drag(c, f, "LEFT", "LEFT", 90, 15)
    f:Hide()
    f:ClearAllPoints()
    f:SetPoint("CENTER")
    f:Show()
    T.deepEq(anchorOf(c, f), place("LEFT", "LEFT", 90, 15))
    T.deepEq(c.ns.db.settings.places, {})
  end)

  -- So a new window must be told to it. Each file of UI/ names the window it makes in the call itself.
  T.it("is kept for every window that the addon makes with the kit", function()
    local ns = W.loadAddon((W.new()))
    local toc = assert(io.open("AzerothAquarium/AzerothAquarium.toc"))
    for line in toc:lines() do
      local file = line:match("^(UI\\%w+%.lua)")
      if file and file ~= "UI\\Kit.lua" then
        local source = assert(io.open("AzerothAquarium/" .. file:gsub("\\", "/")))
        local text = source:read("*a")
        source:close()
        for _, kind in ipairs({ "Panel", "Window" }) do
          for argument in text:gmatch("Kit%." .. kind .. "%(%s*([^,]+),") do
            local name = argument:match('^"([%w_]+)"$')
            T.truthy(name and ns.SavedData.IsPlace(name, place("CENTER", "CENTER", 0, 0)),
              file .. " makes " .. argument .. ", which Core/SavedData.lua does not know")
          end
        end
      end
    end
    toc:close()
  end)
end)

-- The list of residents and the trip panel are both 330 wide and opened by the tank's own buttons. The card has the tank's other
-- edge (ui-style.md section 3).
T.describe("The windows that go with the tank", function()
  local LIST, TRIP, CARD = "AzerothAquariumRoster", "AzerothAquariumTripFrame", "AzerothAquariumResidentCard"
  -- A login with one fish in the open tank.
  local function login()
    local env, ctl = W.new()
    ctl.api("IsInInstance", function() return false, "none" end)
    ctl.api("InCombatLockdown", function() return false end)
    follow(env)
    -- The stub has none of Blizzard's lists, and of their older slider no knob.
    ctl.api("C_XMLUtil.GetTemplateInfo", function(name) if name ~= "WowScrollBoxList" then return {} end end)
    local create = env.CreateFrame
    env.CreateFrame = function(...)
      local frame = create(...)
      if (...) == "Slider" then rawset(frame, "GetThumbTexture", function() return W.newWidget("Texture", nil, frame) end) end
      return frame
    end
    local ns = W.boot(env)
    ns.bus:Emit("CATCH_CONFIRMED", { itemID = 6291, qty = 1, mapID = 1429 })
    ns.TankWindow:Show()
    return { env = env, ctl = ctl, ns = ns, tank = ns.TankWindow.frame }
  end
  -- From where to where a window reaches, counted from the edge of the tank it stands at, or from the middle of the screen.
  local function reach(c, name)
    local f = c.env[name]
    T.eq(f:IsShown(), true, name)
    T.eq(f:GetNumPoints(), 1, name)
    local point, to, toPoint, x = f:GetPoint(1)
    x = x or 0
    local w = f:GetWidth()
    if to == c.tank then
      T.eq(point .. " " .. toPoint, name == CARD and "TOPLEFT TOPRIGHT" or "TOPRIGHT TOPLEFT", name)
    else
      T.truthy(to == nil or to == c.env.UIParent and toPoint == "CENTER", name)
    end
    if point == "CENTER" then return { -w / 2, w / 2 } end
    return point:find("RIGHT") and { x - w, x } or { x, x + w }
  end
  local EDGE, BESIDE = { -338, -8 }, { -676, -346 } -- 8 clear of the tank, and of the other

  T.it("stand side by side at its left edge, in the order they open, and leave the right one to the card", function()
    for _, order in ipairs({ { "Roster", "TripSummary", LIST, TRIP }, { "TripSummary", "Roster", TRIP, LIST } }) do
      local c = login()
      c.ns[order[1]].Toggle()
      T.deepEq(reach(c, order[3]), EDGE)
      c.ns[order[2]].Toggle()
      T.deepEq({ reach(c, order[3]), reach(c, order[4]) }, { EDGE, BESIDE })
      c.ns.ResidentCard.Open(1)
      T.deepEq(reach(c, CARD), { 8, 392 })
      -- The first closes and opens again while the other stands there.
      c.ns[order[1]].Toggle()
      c.ns[order[2]].Show()
      T.deepEq(reach(c, order[4]), BESIDE, "an open one stays where it is")
      c.ns[order[1]].Toggle()
      T.deepEq({ reach(c, order[3]), reach(c, order[4]) }, { EDGE, BESIDE })
      c.ns[order[1]].Toggle()
      c.ns[order[2]].Toggle()
      c.ns[order[2]].Toggle()
      T.deepEq(reach(c, order[4]), EDGE, "alone it takes the edge")
      T.deepEq(c.ctl.errors, {})
    end
  end)

  T.it("have the edge to themselves once the player has dragged the other away", function()
    local c = login()
    c.ns.Roster.Toggle()
    local list = c.env[LIST]
    list:ClearAllPoints() -- as the client leaves one that was moved
    list:SetPoint("TOPLEFT", c.env.UIParent, "TOPLEFT", 40, -60)
    c.ns.TripSummary.Toggle()
    T.deepEq(reach(c, TRIP), EDGE)
  end)

  T.it("open apart from each other too while there is no tank to stand beside, or it is the Watch view", function()
    for _, watching in ipairs({ false, true }) do
      local c = login()
      if watching then c.ns.TankWindow:EnterWatch("slash") else c.ns.TankWindow:Hide() end
      c.ns.TripSummary.Toggle()
      c.ns.Roster.Toggle()
      T.deepEq({ reach(c, LIST), reach(c, TRIP) }, { { -530, -200 }, { -165, 165 } })
      T.eq(select(2, c.env[LIST]:GetPoint(1)), c.env.UIParent)
    end
  end)
end)

-- docs/design/ui-style.md section 6: "Quality colours go through ColorManager, so C_ColorOverrides apply; refresh on
-- COLOR_OVERRIDE_UPDATED". Blizzard's colour settings give the client the new colour, which sends the event at once
-- (SynchronousEvent = true: UI/Blizzard_APIDocumentationGenerated/ColorOverridesDocumentation.lua:84-100), and only after that
-- fill the ColorManager's tables anew (UI/Blizzard_SettingsDefinitions_Frame/Mainline/ColorblindOverrides.lua:89-91, 157-171).
T.describe("A quality's colour that the player changes", function()
  local OLD, NEW = { r = 0, g = 0.5, b = 1 }, { r = 1, g = 0.25, b = 0 }

  -- A login with a panel and a window of the kit that draw a Rare fish's name when they open and, while they are open, with each
  -- LIVING_CHANGED, as the Codex, the card and the list of residents do. c.drawn[name] counts how often.
  local function login()
    local env, ctl = W.new()
    local c = { env = env, ctl = ctl, colour = OLD, drawn = {}, names = {}, windows = {}, heard = {} }
    ctl.api("ColorManager.GetColorDataForItemQuality", function(q) return q == 3 and c.colour or nil end)
    c.ns = W.boot(env)
    for _, event in ipairs({ "LIVING_CATCH", "LIVING_CHANGED", "LIVING_LEVELS", "LIVING_MOTES", "LIVING_FISHING", "LIVING_REMINDER" }) do
      c.ns.bus:On(event, function() c.heard[#c.heard + 1] = event end)
    end
    local Kit = c.ns.Kit
    for name, f in pairs({ panel = Kit.Panel("AzerothAquariumRoster", "Residents", 330, 424),
      window = Kit.Window("AzerothAquariumCodex", "Codex", 133741, 800, 500) }) do
      local text = f:CreateFontString()
      c.windows[name], c.names[name], c.drawn[name] = f, text, 0
      local function draw()
        c.drawn[name] = c.drawn[name] + 1
        text:SetTextColor(Kit.QualityColor(3))
      end
      f:HookScript("OnShow", draw)
      c.ns.bus:On("LIVING_CHANGED", function() if f:IsShown() then draw() end end)
    end
    return c
  end

  -- What Blizzard's settings do: event, once for each quality that changes, then the tables, and then the next frame comes.
  local function recolour(c, event, times)
    for quality = 1, times or 1 do
      if event == "COLOR_OVERRIDE_UPDATED" then c.ctl.fire(event, quality) else c.ctl.fire(event) end
    end
    c.colour = NEW
    c.ctl.advance(0)
  end

  T.it("shows at once in every open window, also when the player goes back to Blizzard's", function()
    for _, event in ipairs({ "COLOR_OVERRIDE_UPDATED", "COLOR_OVERRIDES_RESET" }) do
      local c = login()
      for name, f in pairs(c.windows) do
        f:Show()
        T.deepEq(last(c.names[name], "SetTextColor"), { 0, 0.5, 1 }, name)
      end
      recolour(c, event, 3)
      for name in pairs(c.windows) do
        T.deepEq(last(c.names[name], "SetTextColor"), { 1, 0.25, 0 }, event .. ": " .. name)
        T.eq(c.drawn[name], 2, name .. ": once, however many changed together")
      end
      recolour(c, event)
      T.eq(c.drawn.panel, 3, "and again with the next change")
      T.deepEq(c.ctl.errors, {})
    end
  end)

  T.it("draws no closed window, which shows it when it opens", function()
    local c = login()
    c.windows.panel:Show()
    c.windows.panel:Hide()
    recolour(c, "COLOR_OVERRIDE_UPDATED")
    T.deepEq(c.drawn, { panel = 1, window = 0 })
    for name, f in pairs(c.windows) do
      f:Show()
      T.deepEq(last(c.names[name], "SetTextColor"), { 1, 0.25, 0 }, name)
    end
    T.deepEq(c.ctl.errors, {})
  end)

  T.it("changes nothing in the tank and nothing in the save", function()
    local c = login()
    c.ns.TankWindow:Show()
    local saved, view = c.env.CopyTable(c.env.AzerothAquariumDB), c.ns.Living.View()
    recolour(c, "COLOR_OVERRIDE_UPDATED")
    c.ns.TankWindow.frame:GetScript("OnUpdate")(c.ns.TankWindow.frame, 1 / 30)
    T.deepEq(c.heard, { "LIVING_CHANGED" })
    T.deepEq(c.ns.Living.View(), view)
    T.deepEq(c.env.AzerothAquariumDB, saved)
    T.deepEq(c.ctl.errors, {})
  end)
end)

T.describe("Every piece on a client that cannot say what it has", function()
  T.it("is made from the templates and atlases it is designed on", function()
    local c = client({ mute = true })
    c.env.CreateFrame("GameTooltip", "GameTooltip", c.env.UIParent)
    local Kit = c.Kit
    local button, box, bar, icon, face = Kit.Button(c.parent, "Sweep", function() end), Kit.CoinBox(c.parent),
      Kit.Bar(c.parent, "Blue"), Kit.Icon(c.parent, 37), Kit.Mood(c.parent)
    Kit.Panel("AAQTestPanel", "Residents", 330, 400)
    Kit.Window("AAQTestWindow", "Codex", 133741, 800, 500)
    icon:Set(990006, 3)
    face:Set("content")
    Kit.Tooltip(button, function(tip)
      Kit.FavorLines(tip, { { id = "prize", label = "Prize or better", count = 12, within = 30 } })
    end)
    enter(button)
    T.deepEq((tooltip(c)), { "highlight: Prize or better within 18 more catches", "bar: 0 30 12 12 / 30" })
    for _, template in ipairs({ "UIPanelButtonTemplate", "ColoredProgressBarTemplate", "DefaultPanelFlatTemplate",
      "UIPanelCloseButtonNoScripts", "PortraitFrameTemplate" }) do
      T.eq(#madeWith(c, template), 1, template)
    end
    T.eq(#madeWith(c, "PanelDragBarTemplate"), 2, "one for each window")
    T.eq(#madeWith(c, "BackdropTemplate"), 0)
    T.eq(atlasOf(box.Middle), "_common-coinbox-center")
    T.eq(atlasOf(icon.IconBorder), "auctionhouse-itemicon-border-blue")
    T.eq(atlasOf(face.Face), "UI-PetHappiness")
    T.eq(last(bar.Fill, "SetAtlas")[1], "common-stat-bar-blue")
  end)
end)

T.describe("A client that cannot say what it has, and lacks a template", function()
  T.it("falls back when it refuses the frame", function()
    local lacks = { "UIPanelButtonTemplate", "ColoredProgressBarTemplate", "DefaultPanelFlatTemplate", "PortraitFrameTemplate",
      "BackdropTemplate", "UIPanelCloseButtonNoScripts", "PanelDragBarTemplate", "GameTooltipTemplate" }
    local c = client({ mute = true, lacks = lacks })
    local button = c.Kit.Button(c.parent, "Sweep", function() end)
    T.deepEq(last(button, "SetNormalFontObject"), { "GameFontNormal" })
    T.eq(c.Kit.Bar(c.parent, "Blue"):GetObjectType(), "StatusBar")
    for _, f in ipairs({ c.Kit.Panel("AAQTestPanel", "Residents", 330, 400),
      c.Kit.Window("AAQTestWindow", "Codex", 133741, 800, 500) }) do
      f:Show()
      f.CloseButton:GetScript("OnClick")(f.CloseButton)
      T.eq(f:IsShown(), false)
    end
    c.env.CreateFrame("GameTooltip", "GameTooltip", c.env.UIParent)
    button:SetReason("The floor is empty")
    enter(button)
    T.deepEq(last(c.env.GameTooltip, "GameTooltip_AddErrorLine"), { "The floor is empty" })
  end)
end)

T.describe("A login", function()
  T.it("counts a click on one of our buttons as presence", function()
    local env, ctl = W.new()
    local ns = W.boot(env)
    ctl.api("UnitIsAFK", function() return false end)
    ns.Kit.Button(env.UIParent, "Sweep", function() end):Click()
    ctl.fire("PLAYER_FLAGS_CHANGED", "player")
    local records = ns.db.capture.afk
    T.eq(records[#records].pk, "click", "the latest presence that Adapters/Away.lua knows")
    T.deepEq(ctl.errors, {})
  end)
end)
