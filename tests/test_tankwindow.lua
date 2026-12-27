-- The tank window's Blizzlike chrome (docs/design/ui-style.md section 8, steps M1, M2, M3 and M7, under
-- docs/design/brief.md#decided-blizzlike-ui-2026-12-01), driven through the stub client. Stub-verified only:
-- whether Forever has these templates and whether the close button works in combat (GDD probes P40 and P44;
-- ui-style.md section 9, probes 1, 5 and 10) is client-verified only in the owner's session.
local T = ...
local W = dofile("tests/stubs/wow_env.lua")

local FRAME = "AzerothAquariumTankFrame"
local FISHING_ICON, TOC_ICON = 136245, 133888 -- ui-style.md section 4, item 1
-- ui-style.md row 1: SOUNDKIT.IG_CHARACTER_INFO_OPEN and _CLOSE (SoundKitConstants.lua:36-37); Rule 5 puts every
-- sound behind the one Sounds setting, AzerothAquariumDB.settings.sound (account schema 4).
local OPEN, CLOSE = 839, 840

-- A logged-in client. opts.account and opts.char are the saved variables (by default a schema-4 account save
-- with Sounds on); opts.stubs(ctl) adds API stubs before the addon loads; opts.loaded(ns) changes the addon between its
-- load and the login. Every CreateFrame call is recorded with
-- its template, every texture and font string made on the window itself in `regions`, and every PlaySound call in
-- ctl.sounds.
local function client(opts)
  opts = opts or {}
  local env, ctl = W.new()
  local made, regions = {}, {}
  local create = env.CreateFrame
  env.CreateFrame = function(ftype, name, parent, template, ...)
    for t in tostring(template or ""):gmatch("[^,%s]+") do
      if ctl.lacks and ctl.lacks[t] then error(("CreateFrame: the client has no template %q"):format(t), 2) end
    end
    local frame = create(ftype, name, parent, template, ...)
    made[#made + 1] = { ftype = ftype, name = name, parent = parent, template = template, frame = frame }
    if name == FRAME then
      for kind, method in pairs({ Texture = "CreateTexture", FontString = "CreateFontString" }) do
        local makeRegion = frame[method]
        rawset(frame, method, function(self, rname, layer, rtemplate, ...)
          local region = makeRegion(self, rname, layer, rtemplate, ...)
          regions[#regions + 1] = { kind = kind, layer = layer, template = rtemplate, region = region }
          return region
        end)
      end
    end
    return frame
  end
  ctl.sounds = {}
  ctl.api("PlaySound", function(kit) ctl.sounds[#ctl.sounds + 1] = kit; return true end)
  if opts.stubs then opts.stubs(ctl) end
  local account = opts.account or { schema = 4, settings = { afk = "pause", sound = true } }
  local ns = W.loadAddon(env, nil, { AzerothAquariumDB = account, AzerothAquariumCharDB = opts.char })
  if opts.loaded then opts.loaded(ns) end
  ctl.fire("ADDON_LOADED", "AzerothAquarium")
  ctl.fire("PLAYER_LOGIN")
  return { env = env, ctl = ctl, ns = ns, made = made, regions = regions, win = ns.TankWindow, frame = env[FRAME] }
end

-- The record of the CreateFrame call that made the frame with this name.
local function madeNamed(c, name)
  for _, m in ipairs(c.made) do if m.name == name then return m end end
end

-- The records of every CreateFrame call made with this template.
local function madeWith(c, template)
  local out = {}
  for _, m in ipairs(c.made) do if m.template == template then out[#out + 1] = m end end
  return out
end

-- An account save holding three fish catches, as Capture/Probe.lua records them (class 7/8, Trade Goods: Cooking;
-- synthetic IDs), which the tank shows at login.
local function withFish(account)
  local catches = {}
  for i = 1, 3 do
    catches[i] = { itemID = i, name = "Fish " .. i, quality = 1, item = { icon = 990000 + i, classID = 7, subClassID = 8 } }
  end
  account.capture = { enabled = true, catches = catches, events = {}, meta = {}, apiPresence = {} }
  return account
end

-- Every fish body loads at once (synthetic model files), the window is open, and its fish layer has a size (the stub
-- computes no layout).
local function canShowModels(c)
  for _, a in pairs(c.ns.Visuals.ARCHETYPES) do
    for _, id in ipairs(a.displayIDs) do c.ctl.displayToFile[id] = 990000 + id end
  end
  c.win.layer:SetSize(400, 300)
  c.frame:Show()
end

-- n frames of the window's OnUpdate.
local function step(c, n)
  for _ = 1, n or 1 do c.frame:GetScript("OnUpdate")(c.frame, 1 / 30) end
end

-- A client that lacks these templates: C_XMLUtil.GetTemplateInfo answers nothing for them (it "may return nothing":
-- ForeverAPI docs/systems/XMLUtil.md:14-17) and CreateFrame refuses them. It answers for every other name, and counts
-- the questions in ctl.templateAsks.
local function lacking(...)
  local names = { ... }
  return function(ctl)
    ctl.lacks, ctl.templateAsks = {}, {}
    for _, n in ipairs(names) do ctl.lacks[n] = true end
    ctl.api("C_XMLUtil.GetTemplateInfo", function(name)
      ctl.templateAsks[name] = (ctl.templateAsks[name] or 0) + 1
      if not ctl.lacks[name] then return { type = "Frame", width = 0, height = 0, keyValues = {}, sourceLocation = "" } end
    end)
  end
end

-- How each boot step went (Main.lua records it in capture.meta.modules).
local function bootStep(c, name) return c.ns.db.capture.meta.modules.boot[name] end

-- The arguments of the last recorded call of method on widget.
local function lastCall(widget, method)
  for i = #widget.__calls, 1, -1 do
    if widget.__calls[i][1] == method then return { select(2, unpack(widget.__calls[i])) } end
  end
end

-- A client that knows the Fishing icon (C_Texture.GetFilenameFromFileDataID answers for it).
local function knowsFishingIcon(ctl)
  ctl.api("C_Texture.GetFilenameFromFileDataID", function(id)
    if id == FISHING_ICON then return "Interface/Icons/Trade_Fishing.blp" end
  end)
end

-- The client runs a button's OnClick script when it is clicked, OnDragStart and OnDragStop on the frame a drag began on,
-- and a button's OnMouseUp when it is released.
local function click(button) button:GetScript("OnClick")(button, "LeftButton", false) end
local function dragStart(frame) frame:GetScript("OnDragStart")(frame) end
local function dragStop(frame) frame:GetScript("OnDragStop")(frame) end
local function release(button) button:GetScript("OnMouseUp")(button, "LeftButton") end

-- The resize grip: the window's own button made with no template.
local function grip(c)
  for _, m in ipairs(c.made) do
    if m.ftype == "Button" and m.parent == c.frame and m.template == nil then return m.frame end
  end
end

-- The client's Escape key hides every shown frame named in UISpecialFrames
-- (CloseSpecialWindows: UI/Blizzard_UIParentPanelManager/Shared/UIParentPanelManager.lua:1106-1116).
local function pressEscape(env)
  for _, name in pairs(env.UISpecialFrames) do
    local frame = env[name]
    if frame and frame:IsShown() then frame:Hide() end
  end
end

-- Whether the stub recorded a call of method on widget with exactly these arguments.
local function called(widget, method, ...)
  local want = { ... }
  for _, call in ipairs(widget.__calls) do
    if call[1] == method and #call - 1 == #want then
      local same = true
      for i, v in ipairs(want) do if call[i + 1] ~= v then same = false end end
      if same then return true end
    end
  end
  return false
end

-- Whether region's anchors make its rect exactly target's: SetAllPoints(target), or its TOPLEFT and BOTTOMRIGHT on
-- target's own corners with no offset. (The stub records anchors and computes no layout.)
local function fills(region, target)
  local points = region.__points
  if #points == 1 then return points[1][1] == "ALL" and points[1][2] == target end
  if #points ~= 2 then return false end
  local corners = {}
  for _, p in ipairs(points) do
    local point, rel, relPoint, x, y = p[1], p[2], p[3], p[4], p[5]
    if rel ~= target or (relPoint or point) ~= point or (x or 0) ~= 0 or (y or 0) ~= 0 then return false end
    corners[point] = true
  end
  return corners.TOPLEFT == true and corners.BOTTOMRIGHT == true
end

T.describe("Tank window chrome (M2): Blizzard's ButtonFrameTemplate", function()
  T.it("is made from ButtonFrameTemplate, titled Azeroth Aquarium, with the Fishing icon as its portrait", function()
    local c = client({ stubs = knowsFishingIcon })
    local rec = madeNamed(c, FRAME)
    T.truthy(rec, "the window was made")
    T.eq(rec.ftype, "Frame")
    T.eq(rec.parent, c.env.UIParent)
    T.eq(rec.template, "ButtonFrameTemplate", "the template, alone (no BackdropTemplate)")
    T.eq(c.frame:GetTitleText():GetText(), "Azeroth Aquarium")
    T.eq(c.frame:GetPortrait():GetTexture(), FISHING_ICON)
    T.eq(#c.ctl.errors, 0)
  end)

  -- ui-style.md Rule 7: probe, then fall back to older Blizzard art, never to custom art. Only the client's answer that
  -- it lacks the file falls back; a client that cannot answer keeps the designed art.
  T.it("falls back to the TOC's fish icon when the client says it lacks the Fishing icon", function()
    local answers = { ["no name"] = function() return nil end, ["an empty name"] = function() return "" end }
    for what, answer in pairs(answers) do
      local c = client({ stubs = function(ctl) ctl.api("C_Texture.GetFilenameFromFileDataID", answer) end })
      T.eq(c.frame:GetPortrait():GetTexture(), TOC_ICON, what)
    end
    local bare = client() -- a client without the probe at all
    T.eq(bare.frame:GetPortrait():GetTexture(), FISHING_ICON, "no probe: it cannot answer")
    local failing = client({ stubs = function(ctl)
      ctl.api("C_Texture.GetFilenameFromFileDataID", function() error("probe failed") end)
    end })
    T.eq(failing.frame:GetPortrait():GetTexture(), FISHING_ICON, "a probe that fails cannot answer")
    T.eq(#failing.ctl.errors, 0)
  end)

  -- ui-style.md section 8, step M2: the dialog-box edge, the hand-drawn title strip and the left-aligned title go;
  -- the template draws the frame, the title and the close button.
  T.it("draws no chrome of its own: no title strip, no second title, no second close button", function()
    local c = client()
    local textures, fonts = 0, {}
    for _, r in ipairs(c.regions) do
      if r.kind == "Texture" then textures = textures + 1 else fonts[#fonts + 1] = r end
    end
    T.eq(textures, 0, "textures drawn on the window itself")
    -- W1's watchview slice added the one there is: "Paused while away" (tests/test_watch.lua).
    T.eq(#fonts, 1, "font strings on the window itself: the paused line, no title and no count")
    T.eq(fonts[1].template, "GameFontDisableSmall", "the paused line's font object (ui-style.md Rule 4)")
    T.eq(fonts[1].region, c.win.pausedText)
    T.eq(#madeWith(c, "UIPanelCloseButton"), 0, "a close button of our own")
  end)

  -- ui-style.md section 7, "Don't" 7: the title band "holds the title, close and min/max only". Step M5 took the button that
  -- switched the look away; /aquarium render still does (tests/test_wiring.lua, tests/test_tank.lua).
  T.it("has no button of its own beside the title band, the resize grip and the lantern", function()
    local c = client()
    local buttons = {}
    for _, m in ipairs(c.made) do
      if m.ftype == "Button" and m.parent == c.frame then buttons[#buttons + 1] = m.frame end
    end
    T.eq(#buttons, 3)
    for i, part in ipairs({ "titleBand", "grip", "lantern" }) do T.truthy(buttons[i] == c.win[part], part) end
  end)
end)

T.describe("Tank window chrome: what the template keeps (ui-style.md section 4, item 1)", function()
  T.it("keeps MEDIUM strata, toplevel, clamping, dragging and the Escape entry, and starts hidden", function()
    local c = client()
    T.eq(c.frame.__strata, "MEDIUM")
    T.truthy(called(c.frame, "SetToplevel", true), "toplevel")
    T.truthy(called(c.frame, "SetClampedToScreen", true), "clamped")
    T.truthy(called(c.frame, "SetMovable", true), "movable")
    T.truthy(called(c.win.titleBand, "RegisterForDrag", "LeftButton"), "dragged with the left button")
    T.truthy(c.env.tContains(c.env.UISpecialFrames, FRAME), "Escape closes it")
    T.eq(c.frame:IsShown(), false)
  end)

  T.it("opens at the saved size and place, and saves its size when a drag or a resize ends", function()
    local c = client({ char = { schema = 2, ui = { tank = { w = 600, h = 400, x = 10, y = -20 } } } })
    T.eq(c.frame:GetWidth(), 600)
    T.eq(c.frame:GetHeight(), 400)
    T.deepEq(c.frame.__points, { { "CENTER", c.env.UIParent, "CENTER", 10, -20 } })
    dragStart(c.win.titleBand)
    c.frame:SetSize(640, 420)
    dragStop(c.win.titleBand)
    T.eq(c.env.AzerothAquariumCharDB.ui.tank.w, 640, "saved at the drag's end")
    c.frame:SetSize(700, 450)
    release(grip(c))
    T.eq(c.env.AzerothAquariumCharDB.ui.tank.h, 450, "saved at the resize's end")
  end)

  -- Closeout verifier (verify-schema): a newer version's save, opened read-only, never gains a layout.
  T.it("writes no layout into a read-only save, whatever the window does", function()
    local function future() return { schema = 99, ui = { renderMode = "models", futureField = { 1, 2 } } } end
    local c = client({ char = future() })
    T.truthy(c.ns.readOnly)
    c.ctl.slash("")
    c.frame:SetSize(640, 420)
    dragStop(c.win.titleBand)
    release(grip(c))
    click(c.frame.CloseButton)
    T.deepEq(c.env.AzerothAquariumCharDB, future(), "the character save after login, a drag, a resize and a close")
    local account = client({ account = { schema = 99, capture = { enabled = true } }, char = { schema = 2 } })
    T.truthy(account.ns.readOnly)
    dragStop(account.win.titleBand)
    T.eq(account.env.AzerothAquariumCharDB.ui, nil, "no layout while the account save is read-only")
  end)
end)

T.describe("Tank window chrome (M4): the title band alone moves the window", function()
  -- The client starts a drag only on a frame that asked for it with RegisterForDrag, and tells that frame.
  local function handles(c)
    local frames, found = { c.frame.Inset, c.frame.TitleContainer }, {} -- the template's own, which no CreateFrame tells of
    for _, m in ipairs(c.made) do frames[#frames + 1] = m.frame end
    for _, frame in ipairs(frames) do
      if frame:GetScript("OnDragStart") or lastCall(frame, "RegisterForDrag") then found[#found + 1] = frame end
    end
    return found
  end

  T.it("moves by its title band, Blizzard's PanelDragBarTemplate, and saves its place when it is dropped", function()
    local c = client()
    local band = c.win.titleBand
    local made = madeWith(c, "PanelDragBarTemplate")
    T.eq(#made, 1)
    T.eq(made[1].frame, band)
    T.eq(made[1].parent, c.frame, "the bar moves its parent (SharedUIPanelTemplates.lua:1541-1545)")
    T.truthy(fills(band, c.frame.TitleContainer), "over the template's title")
    c.ctl.slash("")
    dragStart(band)
    T.truthy(called(c.frame, "StartMoving"))
    T.eq(called(c.frame, "StopMovingOrSizing"), false, "it hangs on the mouse")
    rawset(c.frame, "GetCenter", function() return 700, 380 end) -- where the mouse has it
    rawset(c.env.UIParent, "GetCenter", function() return 640, 400 end)
    dragStop(band)
    local calls = c.frame.__calls
    T.eq(calls[#calls - 1][1], "StopMovingOrSizing")
    T.deepEq(calls[#calls], { "SetUserPlaced", false }, "and out of the client's layout cache")
    local saved = c.env.AzerothAquariumCharDB.ui.tank
    T.deepEq({ saved.x, saved.y }, { 60, -20 })
    T.eq(#c.ctl.errors, 0)
  end)

  -- Whether a frame that is hidden in the middle of a drag still hears of its end is not known here. So the drag ends with
  -- the window: closed by Escape, or hidden with the whole interface.
  T.it("keeps the place it was dragged to when it closes in the middle of the drag", function()
    local c = client()
    local function saved() return c.env.AzerothAquariumCharDB.ui.tank.w end
    local function stops()
      local n = 0
      for _, call in ipairs(c.frame.__calls) do if call[1] == "StopMovingOrSizing" then n = n + 1 end end
      return n
    end
    c.ctl.slash("")
    dragStart(c.win.titleBand)
    c.frame:SetSize(640, 420) -- the width stands for the place, which the stub does not work out
    pressEscape(c.env)
    T.deepEq({ stops(), saved() }, { 1, 640 }, "let go and saved")
    T.eq(lastCall(c.frame, "SetUserPlaced")[1], false)
    c.ctl.slash("")
    c.frame:SetSize(700, 450)
    pressEscape(c.env)
    T.deepEq({ stops(), saved() }, { 1, 640 }, "the next close is no drag's end")
    c.ctl.slash("")
    dragStart(c.win.titleBand)
    dragStop(c.win.titleBand)
    local ended = stops()
    pressEscape(c.env)
    T.eq(stops(), ended, "nor is one after the drag has ended")
  end)

  T.it("takes a drag that starts on the water, or anywhere else, for no drag", function()
    local c = client()
    T.deepEq({ #handles(c), handles(c)[1] == c.win.titleBand }, { 1, true })
    T.eq(called(c.frame, "EnableMouse", true), true, "a click on the water still does not reach the world")
  end)
end)

-- Where a region lies in a window of w by h: its edges, counted from the window's top left corner, down and to the right.
-- Worked out from its anchors, which must all be on the window's own corners, and its height when they do not give one.
local function edges(c, region, w, h)
  local at = {}
  for _, p in ipairs(region.__points) do
    local point, rel, relPoint, x, y = unpack(p)
    T.truthy(rel == c.frame, "anchored to the window")
    local across, down = (relPoint:find("RIGHT") and w or 0) + x, (relPoint:find("BOTTOM") and h or 0) - y
    if point:find("LEFT") then at.left = across end
    if point:find("RIGHT") then at.right = across end
    if point:find("TOP") then at.top = down end
    if point:find("BOTTOM") then at.bottom = down end
  end
  at.top = at.top or at.bottom - region:GetHeight()
  at.bottom = at.bottom or at.top + region:GetHeight()
  return at
end

T.describe("The room round the well: a subheader above it and a button bar below", function()
  local SMALLEST, LARGEST = { 320, 220 }, { 1600, 1000 } -- the window's own bounds (ui-style.md section 4, item 4)
  local windows = {
    ["Blizzard's window"] = { titleEnds = 21, left = 4, right = 6 }, -- SharedUIPanelTemplates.xml:597-601, 714-718
    ["the classic dialog box"] = { titleEnds = 24, left = 7, right = 7, stubs = lacking("ButtonFrameTemplate") },
  }
  for what, window in pairs(windows) do
    T.it("in " .. what .. ", at every size it can have", function()
      local c = client({ stubs = window.stubs })
      T.deepEq(lastCall(c.frame, "SetResizeBounds"), { 320, 220, 1600, 1000 })
      local well = c.win.layer.__points[1][2] -- the fish swim in all of it
      local title = c.win.titleBand.__points[1][2]
      if #title.__points > 0 then -- the stub gives the template's own title no place
        local band = edges(c, title, 320, 220)
        T.eq(band.bottom, window.titleEnds)
        T.truthy(band.left > 0 and band.right <= 320 - 26, "clear of the close button")
      end
      for _, size in ipairs({ SMALLEST, LARGEST }) do
        local w, h = unpack(size)
        local wet, sub, bar = edges(c, well, w, h), edges(c, c.win.subheader, w, h), edges(c, c.win.buttonBar, w, h)
        T.deepEq({ wet.left, w - wet.right, wet.top, h - wet.bottom }, { window.left, window.right, 78, 26 }, "the well")
        T.truthy(wet.bottom - wet.top >= 100, "water enough")
        T.truthy(sub.top >= window.titleEnds - 1 and sub.bottom <= wet.top, "between the title and the well")
        T.truthy(sub.bottom - sub.top >= 48, "two lines of controls")
        T.truthy(sub.left >= 4 and sub.right <= w - 4, "inside the frame")
        local lantern = edges(c, c.win.lantern, w, h)
        T.truthy(lantern.top >= window.titleEnds and lantern.top + 32 <= sub.bottom and lantern.left >= sub.left,
          "the lantern is in it, and off the band that drags")
        T.truthy(bar.top >= wet.bottom and bar.bottom <= h - 4, "below the well")
        T.eq(bar.bottom - bar.top, 22, "as high as a button (ui-style.md section 6)")
        T.truthy(bar.left >= 4 and bar.right <= w - 20, "clear of the resize grip")
      end
      T.deepEq({ c.win.subheader:GetParent() == c.frame, c.win.buttonBar:GetParent() == c.frame }, { true, true })
      T.deepEq({ c.win.subheader:IsShown(), c.win.buttonBar:IsShown() }, { true, true })
      T.eq(#c.ctl.errors, 0)
    end)
  end

  -- The paused line is drawn on the window itself, so what the subheader draws must lie under it, as the Inset's own
  -- background does, which is at its parent's level too (useParentLevel: SharedUIPanelTemplates.xml:389).
  T.it("puts the subheader level with the window, under the lantern", function()
    local c = client()
    T.eq(c.win.subheader:GetFrameLevel(), c.frame:GetFrameLevel())
    T.truthy(c.win.lantern:GetFrameLevel() > c.win.subheader:GetFrameLevel())
  end)
end)

T.describe("What others put on the window (UI/TankBar.lua, UI/MoteView.lua)", function()
  T.it("asks each for its part once, when everything they stand on is there", function()
    local seen = {}
    local c = client({ loaded = function(ns)
      for _, name in ipairs({ "TankBar", "MoteView" }) do
        ns[name].Attach = function(win)
          seen[#seen + 1] = name
          T.eq(win, ns.TankWindow)
          for _, part in ipairs({ "frame", "subheader", "buttonBar", "layer", "tank" }) do T.truthy(win[part], part) end
        end
      end
    end })
    T.deepEq(seen, { "TankBar", "MoteView" })
    c.win:Create(c.ns.tank)
    T.eq(#seen, 2, "the window is there already")
    T.eq(#c.ctl.errors, 0)
  end)

  T.it("opens without a part that fails, which is recorded and told, or that is not there", function()
    local attached = false
    local c = client({ loaded = function(ns)
      ns.TankBar.Attach = function() error("no bar today", 0) end
      ns.MoteView.Attach = function() attached = true end
    end })
    T.eq(bootStep(c, "tank"), "ok")
    T.eq(attached, true, "the next one still has its turn")
    local errors = c.ns.db.capture.errors
    T.deepEq({ #errors, errors[1].where, errors[1].msg }, { 1, "Tank:TankBar", "no bar today" })
    T.deepEq(c.ctl.errors, { "no bar today" }, "the client's error handler hears of it")
    c.ctl.slash("")
    T.eq(c.frame:IsShown(), true)
    step(c, 3)
    T.eq(#c.ctl.errors, 1)
    local bare = client({ loaded = function(ns) ns.TankBar, ns.MoteView = nil, {} end })
    T.eq(bootStep(bare, "tank"), "ok")
    T.eq(#bare.ctl.errors, 0)
  end)

  T.it("calls OnFrame's functions with each frame it draws: the seconds since the last and the water's size", function()
    local c = client()
    local first, second = {}, {}
    c.win.OnFrame(function(...) first[#first + 1] = { ... } end)
    c.win.OnFrame(function(...) second[#second + 1] = { ... } end)
    c.win.layer:SetSize(0, 0)
    step(c)
    T.eq(#first, 0, "no water to draw in yet")
    c.win.layer:SetSize(400, 300)
    c.frame:GetScript("OnUpdate")(c.frame, 0.25)
    T.deepEq(first, { { 0.25, 400, 300 } })
    T.deepEq(second, first)
  end)

  T.it("begins a function that a frame brings with the next frame", function()
    local c = client()
    c.win.layer:SetSize(400, 300)
    local ran = 0
    local function more()
      ran = ran + 1
      if ran < 50 then c.win.OnFrame(more) end
    end
    c.win.OnFrame(more)
    step(c)
    T.eq(ran, 1)
    step(c)
    T.eq(ran, 3)
  end)

  T.it("goes on drawing past one of them that fails, and tells of it once, not with every frame", function()
    local c = client({ account = withFish({ schema = 4, settings = { afk = "pause", sound = true } }) })
    c.win.layer:SetSize(400, 300)
    local drawn = 0
    c.win.OnFrame(function() error("no motes", 0) end)
    c.win.OnFrame(function() drawn = drawn + 1 end)
    step(c, 5)
    T.eq(drawn, 5)
    T.truthy(next(c.win.sprites), "the fish swim")
    local errors = c.ns.db.capture.errors
    T.deepEq({ #errors, errors[1].where, errors[1].msg, errors[1].n }, { 1, "Tank:frame", "no motes", 1 })
    T.deepEq(c.ctl.errors, { "no motes" })
  end)
end)

T.describe("Tank window chrome (M1): the close button", function()
  -- HideUIPanel refuses addon code in combat (UI/Blizzard_UIParentPanelManager/Shared/UIParentPanelManager.lua:853-861,
  -- 905-921), so the template's own close button, which hides through it (ui-style.md Rule 1), fails there.
  local function inCombat(ctl)
    ctl.api("InCombatLockdown", function() return true end)
    ctl.api("HideUIPanel", function() error("HideUIPanel: addons may not hide panels in combat") end)
  end

  T.it("hides the window with a plain Hide, never through HideUIPanel, in combat too", function()
    local c = client({ stubs = inCombat })
    c.frame:Show()
    local close = c.frame.CloseButton
    T.eq(close:GetParent(), c.frame, "the template's own close button")
    click(close)
    T.eq(c.frame:IsShown(), false)
    T.eq(#c.ctl.errors, 0)
  end)
end)

T.describe("Tank window chrome (M3): the template's Inset is the water well", function()
  T.it("fills the Inset with the water and the fish layer", function()
    local c = client()
    local inset = c.frame.Inset
    T.truthy(fills(c.win.water, inset), "the water's rect is the Inset's")
    T.truthy(fills(c.win.layer, inset), "the fish layer's rect is the Inset's")
    -- A texture of the Inset draws over the Inset's own background (InsetFrameTemplate's Bg, BACKGROUND -5:
    -- SharedUIPanelTemplates.xml:394-396); one of the window would lie under it.
    T.eq(c.win.water:GetParent(), inset, "the water is drawn in the Inset")
  end)

  T.it("lays Blizzard's ShadowOverlay over the whole well above every model, and the Inset's border above it", function()
    local c = client({ account = withFish({ schema = 4, settings = { afk = "pause", sound = true } }) })
    canShowModels(c)
    local shadows = madeWith(c, "ShadowOverlayTemplate")
    T.eq(#shadows, 1, "one shadow overlay")
    local shadow = shadows[1].frame
    T.truthy(fills(shadow, c.frame.Inset), "over the whole well")
    -- Both 3D looks: the scene's ModelScene, then one PlayerModel per fish, all made inside the fish layer.
    for _, mode in ipairs({ "scene", "models" }) do
      T.eq(c.win:SetRenderMode(mode), true)
      step(c, 3)
    end
    local kinds = {}
    for _, m in ipairs(c.made) do
      if (m.ftype == "ModelScene" or m.ftype == "PlayerModel") and m.parent == c.win.layer then
        kinds[m.ftype] = true
        T.truthy(shadow:GetFrameLevel() > m.frame:GetFrameLevel(),
          ("the shadow (%d) above a %s (%d)"):format(shadow:GetFrameLevel(), m.ftype, m.frame:GetFrameLevel()))
      end
    end
    T.truthy(kinds.ModelScene and kinds.PlayerModel, "both kinds of model were made")
    local border = c.frame.Inset.NineSlice
    T.truthy(border:GetFrameLevel() > shadow:GetFrameLevel(), "the Inset's border above the shadow")
    T.eq(#c.ctl.errors, 0)
  end)
end)

-- Codex pass 1 (major, reproduced red first): ui-style.md Rule 7 says to probe every template once
-- (C_XMLUtil.GetTemplateInfo) and fall back to older Blizzard art, never to custom art; a client without
-- ButtonFrameTemplate got no tank window at all.
T.describe("Tank window chrome (Rule 7): probe each template, then fall back to older Blizzard art", function()
  local function refusesHideUIPanel(ctl)
    ctl.api("HideUIPanel", function() error("HideUIPanel: addons may not hide panels in combat") end)
  end

  T.it("falls back to Blizzard's dialog-box window when the client lacks ButtonFrameTemplate", function()
    local c = client({ stubs = function(ctl) lacking("ButtonFrameTemplate")(ctl); refusesHideUIPanel(ctl) end })
    T.eq(bootStep(c, "tank"), "ok")
    T.eq(#c.ctl.errors, 0)
    T.eq(c.ctl.templateAsks.ButtonFrameTemplate, 1, "asked once")
    T.eq(madeNamed(c, FRAME).template, "BackdropTemplate")
    -- The classic dialog box's edge and dark fill (docs/research/wow-assets.md:198-199,483).
    local backdrop = lastCall(c.frame, "SetBackdrop")[1]
    T.eq(backdrop.edgeFile, "Interface\\DialogFrame\\UI-DialogBox-Border")
    T.eq(backdrop.bgFile, "Interface\\DialogFrame\\UI-DialogBox-Background-Dark")
    local titles = {}
    for _, r in ipairs(c.regions) do if r.template == "GameFontNormal" then titles[#titles + 1] = r.region end end
    T.eq(#titles, 1, "one title, in GameFontNormal")
    T.eq(titles[1]:GetText(), "Azeroth Aquarium")
    local well = c.win.water:GetParent()
    T.truthy(well ~= c.frame and fills(c.win.water, well) and fills(c.win.layer, well), "a well of its own")
    T.eq(#madeWith(c, "ShadowOverlayTemplate"), 1, "the shadow still lies over the well")
    local closes = madeWith(c, "UIPanelCloseButtonNoScripts")
    T.eq(#closes, 1, "Blizzard's close button, without its HideUIPanel script")
    c.ctl.slash("")
    click(closes[1].frame)
    T.eq(c.frame:IsShown(), false, "closed with a plain Hide")
    T.deepEq(c.ctl.sounds, { OPEN, CLOSE })
  end)

  T.it("draws no shadow when the client lacks ShadowOverlayTemplate, and still lifts the Inset's border", function()
    local c = client({ account = withFish({ schema = 4, settings = { afk = "pause", sound = true } }),
      stubs = lacking("ShadowOverlayTemplate") })
    T.eq(bootStep(c, "tank"), "ok")
    T.eq(#madeWith(c, "ShadowOverlayTemplate"), 0)
    canShowModels(c)
    T.eq(c.win:SetRenderMode("scene"), true)
    step(c, 3)
    local border = c.frame.Inset.NineSlice
    for _, m in ipairs(c.made) do
      if m.ftype == "ModelScene" and m.parent == c.win.layer then
        T.truthy(border:GetFrameLevel() > m.frame:GetFrameLevel(), "the Inset's border above the scene")
      end
    end
    T.eq(#c.ctl.errors, 0)
  end)

  -- Codex pass 2 (minor): only a second build in the same module instance shows the cache answering (Rule 7: "once
  -- per name and cache the answer").
  T.it("asks the client about each template once, however often the window is built", function()
    local c = client({ stubs = lacking("ShadowOverlayTemplate") })
    c.win.frame = nil -- a second build in the same session
    c.win:Create(c.ns.tank)
    T.eq(c.ctl.templateAsks.ButtonFrameTemplate, 1, "a template the client has")
    T.eq(c.ctl.templateAsks.PanelDragBarTemplate, 1, "another it has")
    T.eq(c.ctl.templateAsks.ShadowOverlayTemplate, 1, "a template the client lacks")
    T.eq(#c.ctl.errors, 0)
  end)

  local EVERY = { "ButtonFrameTemplate", "BackdropTemplate", "UIPanelCloseButtonNoScripts", "ShadowOverlayTemplate",
    "PanelDragBarTemplate", "SquareIconButtonTemplate", "MaximizeMinimizeButtonFrameTemplate" }
  T.it("opens, moves and closes on a client that lacks any one of them, and on one that lacks all and cannot say so", function()
    local clients = { ["all of them"] = function(ctl)
      ctl.lacks = {}
      for _, name in ipairs(EVERY) do ctl.lacks[name] = true end
    end }
    for _, name in ipairs(EVERY) do clients[name] = lacking(name) end
    for what, stubs in pairs(clients) do
      local c = client({ stubs = stubs })
      T.eq(bootStep(c, "tank"), "ok", what)
      T.eq(#c.ctl.errors, 0, what)
      c.ctl.slash("")
      T.eq(c.frame:IsShown(), true, what)
      T.truthy(called(c.win.titleBand, "RegisterForDrag", "LeftButton"), what)
      dragStart(c.win.titleBand)
      T.truthy(called(c.frame, "StartMoving"), what)
      dragStop(c.win.titleBand)
      T.truthy(called(c.frame, "StopMovingOrSizing"), what)
      T.truthy(c.win.subheader:IsShown() and c.win.buttonBar:IsShown(), what)
      pressEscape(c.env)
      T.eq(c.frame:IsShown(), false, what)
    end
  end)

  T.it("still opens, wearing no art of its own, on a client that lacks every template it uses", function()
    local c = client({ stubs = lacking(unpack(EVERY)) })
    T.eq(bootStep(c, "tank"), "ok")
    T.eq(#c.ctl.errors, 0)
    T.eq(madeNamed(c, FRAME).template, nil, "a plain frame")
    T.eq(#madeWith(c, "UIPanelCloseButtonNoScripts"), 0, "no close button: Escape and /aquarium close it")
    c.ctl.slash("")
    T.eq(c.frame:IsShown(), true)
    pressEscape(c.env)
    T.eq(c.frame:IsShown(), false)
  end)
end)

T.describe("Tank window chrome (M7): open and close sounds behind the Sounds setting", function()
  T.it("plays the open sound on show and the close sound on hide, however the window opens or closes", function()
    local c = client()
    T.deepEq(c.ctl.sounds, {}, "logging in plays nothing")
    c.ctl.slash("") -- /aquarium opens it
    T.deepEq(c.ctl.sounds, { OPEN })
    pressEscape(c.env)
    T.deepEq(c.ctl.sounds, { OPEN, CLOSE }, "Escape")
    c.ctl.slash("")
    click(c.frame.CloseButton)
    T.deepEq(c.ctl.sounds, { OPEN, CLOSE, OPEN, CLOSE }, "the close button")
    c.ctl.slash("")
    c.ctl.slash("")
    T.deepEq(c.ctl.sounds, { OPEN, CLOSE, OPEN, CLOSE, OPEN, CLOSE }, "/aquarium twice")
    T.eq(#c.ctl.errors, 0)
  end)

  T.it("plays nothing while Sounds is off, and follows the setting when it changes", function()
    local c = client({ account = { schema = 4, settings = { afk = "pause", sound = false } } })
    c.ctl.slash("")
    c.ctl.slash("")
    T.deepEq(c.ctl.sounds, {}, "Sounds off")
    c.ns.db.settings.sound = true
    c.ctl.slash("")
    T.deepEq(c.ctl.sounds, { OPEN }, "turned on")
    c.ns.db.settings.sound = false
    c.ctl.slash("")
    T.deepEq(c.ctl.sounds, { OPEN }, "turned off again")
  end)

  -- docs/design/living-barrel.md section 4: such a save "holds that addon's shape", whatever its settings.sound says.
  T.it("plays nothing under a newer version's account save, opened read-only", function()
    for _, sound in ipairs({ 1, true }) do
      local c = client({ account = { schema = 99, settings = { sound = sound } } })
      T.truthy(c.ns.readOnly)
      c.ctl.slash("")
      c.ctl.slash("")
      T.deepEq(c.ctl.sounds, {})
    end
  end)
end)

-- docs/design/gdd.md:675-692: one meaning for each channel, and what each is in the icon tank.
T.describe("What a fish in the water shows of itself", function()
  -- One frame of a tank with these fish: { id =, what ns.Living says of the resident }. The water is 1000 by 1000 and every
  -- fish at its far side, where a sprite is a tenth of that. No time goes by, so none of them moves.
  local function draw(c, rows)
    for _, row in ipairs(rows) do
      row.style, row.itemID, row.icon = "midwater", row.itemID or 990000 + row.id, row.icon or 991000 + row.id
    end
    c.ns.tank:Sync(rows, 12)
    for _, s in ipairs(c.ns.tank.swimmers) do s.z = 1 end
    c.win.layer:SetSize(1000, 1000)
    c.frame:GetScript("OnUpdate")(c.frame, 0)
  end
  local function desaturation(sprite) return lastCall(sprite, "SetDesaturation")[1] end

  -- The glint is Interface\Cooldown\star4, fileID 131010 (docs/research/wow-assets.md:213). Every texture made in the water from
  -- now on is noted with its draw layer, so that a test can find those.
  local STAR = 131010
  local function watchTheWater(c)
    local layer, made = c.win.layer, {}
    local create = layer.CreateTexture
    rawset(layer, "CreateTexture", function(self, name, drawLayer, template, sublevel)
      local region = create(self, name, drawLayer, template, sublevel)
      made[#made + 1] = { region = region, layer = drawLayer, sublevel = sublevel or 0 }
      rawset(region, "CreateAnimationGroup", function() error("nothing of ours pulses", 2) end) -- ui-style.md section 5
      return region
    end)
    return made
  end
  -- The stars that show, each as its record in made.
  local function stars(made)
    local out = {}
    for _, m in ipairs(made) do
      if m.region:GetTexture() == STAR and m.region:IsShown() then out[#out + 1] = m end
    end
    return out
  end

  -- A login takes 25 ms, so most of these share one. Each draws a tank of its own.
  local shared = client()
  local regions = watchTheWater(shared)
  shared.env.HIGHLIGHT_FONT_COLOR = shared.env.CreateColor(1, 1, 0.75) -- not quite white, to tell it from a texture's own colour

  T.it("its mood in how much colour it has left", function()
    local c = shared
    local moods = { { "content", 0 }, { "making", 0.4 }, { "peckish", 0.4 }, { "sulking", 0.85 } } -- K50 (gdd.md:229)
    for _, want in ipairs(moods) do
      draw(c, { { id = 1, mood = want[1] } })
      T.eq(desaturation(c.win.sprites[1]), want[2], want[1])
    end
    draw(c, { { id = 1 } })
    T.eq(desaturation(c.win.sprites[1]), 0, "a catch that is no resident has no mood")
  end)

  T.it("its picture, or the TOC's fish where the client lacks that", function()
    local c = client({ stubs = function(ctl)
      ctl.api("C_Texture.GetFilenameFromFileDataID", function(file) if file ~= 991001 then return "Interface/File.blp" end end)
    end })
    draw(c, { { id = 1 }, { id = 2 } })
    T.deepEq({ c.win.sprites[1]:GetTexture(), c.win.sprites[2]:GetTexture() }, { TOC_ICON, 991002 })
    c.ns.tank.swimmers[1].id, c.ns.tank.swimmers[1].icon = 3, nil
    step(c)
    T.eq(c.win.sprites[3]:GetTexture(), TOC_ICON, "or where nobody knows which")
  end)

  -- The client learns of an item that the catalogue lacks a moment after the catch, and Env.itemIcon answers with the TOC's fish
  -- until then.
  T.it("its own picture as soon as the tank has it, and that is set once", function()
    local c = shared
    draw(c, {})
    draw(c, { { id = 1, icon = TOC_ICON }, { id = 2 } })
    local sprite, set = c.win.sprites[1], {}
    T.eq(sprite:GetTexture(), TOC_ICON)
    local setTexture = sprite.SetTexture
    rawset(sprite, "SetTexture", function(self, file)
      set[#set + 1] = file
      return setTexture(self, file)
    end)
    for _ = 1, 3 do draw(c, { { id = 1 }, { id = 2 } }) end
    T.eq(c.win.sprites[1], sprite)
    T.eq(sprite:GetTexture(), 991001)
    T.deepEq(set, { 991001 })
    rawset(sprite, "SetTexture", nil)
  end)

  -- K68 (gdd.md:247): Runt 0.85 to Colossal 1.35, here in even steps, and a Lunker 1.5.
  T.it("its grade in its size", function()
    local c = shared
    local sizes, rows = { 85, 95, 105, 115, 125, 135, 150 }, {}
    for grade = 1, 7 do rows[grade] = { id = grade, grade = grade, lunker = grade == 7 } end
    rows[8] = { id = 8 }
    sizes[8] = 100 -- a catch that is no resident has no grade
    draw(c, rows)
    for id, size in ipairs(sizes) do T.deepEq({ c.win.sprites[id]:GetSize() }, { size, size }, "grade " .. id) end
  end)

  -- K68: Ghost 0.55, Opaline 0.8. gdd.md:683, :692: what shines has a glint, Gleam and Opaline.
  -- A layer has the sublevels -8 to 7 (UI/Blizzard_SharedXML/UI.xsd:901-908), and no chamber holds more than 12 fish (K26).
  T.it("how near to the glass it is, in what it covers: each fish the ones behind it, and a glint all of them", function()
    local c, made, rows = shared, regions, {}
    for id = 1, 12 do rows[id] = { id = id, sheen = id == 1 and "Gleam" or nil } end
    draw(c, rows)
    for i, s in ipairs(c.ns.tank.swimmers) do s.z = (i * 5 % 12) / 12 end
    c.frame:GetScript("OnUpdate")(c.frame, 0)
    local levels = {}
    for i, s in ipairs(c.ns.tank.swimmers) do
      local layer, level = unpack(lastCall(c.win.sprites[i], "SetDrawLayer"))
      T.eq(layer, "ARTWORK")
      T.truthy(level >= -8 and level < stars(made)[1].sublevel and stars(made)[1].sublevel <= 7, "under the glint: " .. level)
      levels[s.z * 12] = level
    end
    for z = 1, 11 do T.truthy(levels[z] < levels[z - 1], "farther, so lower") end
  end)

  T.it("its sheen in how much shows through it, and in a glint", function()
    local c, made = shared, regions
    for _, want in ipairs({ { nil, 1, 0 }, { "Opaline", 0.8, 1 }, { "Ghost", 0.55, 0 }, { "Gleam", 1, 1 } }) do
      local sheen, alpha, glints = unpack(want, 1, 3)
      draw(c, { { id = 1, sheen = sheen } })
      T.eq(c.win.sprites[1]:GetAlpha(), alpha, tostring(sheen))
      T.eq(#stars(made), glints, tostring(sheen))
    end
  end)

  -- ui-style.md section 5: "Pulsing" stands under "Never". White, because a gold star is a mote (section 4, item 10).
  T.it("its glint as a steady white star on its upper edge", function()
    local c, made = shared, regions
    draw(c, { { id = 1, sheen = "Gleam", mood = "sulking", grade = 6 } })
    local fish, sprite, star = c.ns.tank.swimmers[1], c.win.sprites[1], stars(made)[1]
    T.deepEq(lastCall(star.region, "SetBlendMode"), { "ADD" })
    T.deepEq(lastCall(star.region, "SetVertexColor"), { 1, 1, 0.75 })
    T.eq(star.region:GetAlpha(), 1)
    T.eq(star.layer, "ARTWORK", "under whatever else the water shows, which draws in the layers above")
    T.truthy(star.sublevel > 0, "over every fish")
    -- Where the star is: its middle from the water's bottom left corner, and half its size.
    local function place()
      local points = star.region.__points
      T.eq(#points, 1, "anchored once per frame")
      local point, rel, corner, x, y = unpack(points[1])
      T.truthy(point == "CENTER" and rel == c.win.layer and corner == "BOTTOMLEFT")
      return x, y, star.region:GetHeight() / 2
    end
    fish.x, fish.y = 0.25, 0.5
    c.frame:GetScript("OnUpdate")(c.frame, 0)
    local x, y, half = place()
    T.eq(sprite:GetHeight(), 135)
    T.deepEq({ x, y }, { 250, 567.5 }, "the middle of the sprite's upper edge")
    T.eq(star.region:GetWidth(), 2 * half)
    T.truthy(half >= 135 / 6 and half <= 135 / 3, "a part of the fish: " .. half)
    fish.y = 0.95 -- as high as a fish swims (ns.Motion), where the water's edge cuts its sprite
    c.frame:GetScript("OnUpdate")(c.frame, 0)
    x, y, half = place()
    T.deepEq({ x, y + half }, { 250, 1000 }, "whole, just under the water's edge")
    -- Nothing about it changes with time.
    fish.y = 0.5
    local calls, count = #star.region.__calls, #made
    for _ = 1, 60 do
      step(c)
      T.deepEq({ #star.region.__calls, star.region:GetAlpha(), #stars(made), #made }, { calls, 1, 1, count })
    end
  end)

  -- gdd.md:683: a matched pair of a mythic mark shines too. Of the carrier of one mark nothing shows (living-barrel.md section 3).
  T.it("a matched mark in a glint, as the saved fish has it", function()
    local saved = client({ account = withFish({ schema = 4, settings = { afk = "pause", sound = true } }) })
    local Genetics, defs, residents = saved.ns.Genetics, saved.ns.Genes.defs, saved.ns.db.aquarium.residents
    for id, mark in ipairs({ { "none", "none" }, { "Starlit", "Starlit" }, { "Starlit", "none" } }) do
      local genome = Genetics.deserialize(defs, residents[id].traits)
      genome.mark, genome.sheen = mark, { "Plain", "Plain" }
      residents[id].traits = Genetics.serialize(defs, genome)
    end
    -- Its own login: these three are the save's. Without the bar and the motes, which ask for the view on their own account.
    local c = client({ account = saved.ns.db, loaded = function(ns) ns.TankBar, ns.MoteView = nil, nil end })
    local made, view = watchTheWater(c), c.ns.Living.View
    c.win.layer:SetSize(1000, 1000)
    for _, s in ipairs(c.ns.tank.swimmers) do s.x = s.id / 4 end
    c.ns.Living.View = function() error("no view today", 0) end -- a frame draws what swims, and asks for nothing
    c.frame:GetScript("OnUpdate")(c.frame, 0)
    T.eq(#stars(made), 1)
    T.eq(stars(made)[1].region.__points[1][4], 500, "the second fish")
    T.truthy(c.ns.tank:AddFromCatch({ itemID = 990004 }, "fish"), "a catch that is no resident")
    step(c, 30)
    T.eq(#stars(made), 1)
    T.eq(#c.ctl.errors, 0)
    -- One that comes while there is no view is drawn once there is one again, star and all.
    local now = c.ns.db.aquarium.residents
    now[2], now[4] = nil, now[2]
    c.ns.Living.SetFast(false) -- as every change does, it has the tank drawn anew
    T.deepEq(c.ctl.errors, { "no view today" })
    c.ns.Living.View = view
    c.ns.Living.SetFast(false)
    c.frame:GetScript("OnUpdate")(c.frame, 0)
    T.eq(#stars(made), 1)
    T.eq(c.win.glints[c.win.sprites[4]], stars(made)[1].region)
  end)

  -- UI/Renderer3D.lua has a look of its own, by the species. Until a model has loaded, the fish wears its sprite, star and all.
  T.it("nothing of this while its model draws it, which keeps the renderer's own look", function()
    for _, mode in ipairs({ "scene", "models" }) do
      local c = client()
      local made, twins = watchTheWater(c), {}
      c.win:SetRenderMode(mode)
      draw(c, { { id = 1, itemID = 6291, mood = "sulking", grade = 7, lunker = true, sheen = "Opaline" },
        { id = 2, itemID = 6291, mood = "content" } })
      T.deepEq({ c.win.sprites[1]:IsShown(), #stars(made) }, { true, 1 }, "still loading")
      canShowModels(c)
      for _, s in ipairs(c.ns.tank.swimmers) do s.x, s.y, s.facing = 0.5, 0.5, 1 end
      c.win.renderer:ReleaseAll()
      c.frame:GetScript("OnUpdate")(c.frame, 0)
      T.deepEq({ next(c.win.sprites) == nil, #stars(made) }, { true, 0 }, "no sprite and no star")
      for i = 1, 2 do
        local widget = c.win.renderer:WidgetFor(i)
        twins[i] = { calls = widget.__calls, alpha = widget:GetAlpha(), w = widget.__w, h = widget.__h }
      end
      T.deepEq(twins[1], twins[2], mode .. ": two of one species look alike")
      T.eq(#c.ctl.errors, 0)
    end
  end)

  T.it("nothing of the fish that wore its sprite before", function()
    local c, made = shared, regions
    draw(c, { { id = 1, mood = "sulking", grade = 7, lunker = true, sheen = "Opaline" } })
    local sprite, star = c.win.sprites[1], stars(made)[1].region
    draw(c, {})
    T.deepEq({ sprite:IsShown(), #stars(made) }, { false, 0 }, "the star leaves with its fish")
    draw(c, { { id = 2, mood = "content", grade = 1 } })
    T.eq(c.win.sprites[2], sprite)
    T.deepEq({ desaturation(sprite), sprite:GetAlpha(), sprite:GetWidth(), #stars(made) }, { 0, 1, 85, 0 })
    draw(c, {})
    draw(c, { { id = 3, sheen = "Gleam" } })
    T.eq(c.win.sprites[3], sprite)
    T.eq(stars(made)[1].region, star, "and the star is pooled with the sprite")
    draw(c, { { id = 3 } })
    T.eq(#stars(made), 0, "a fish that shines no more")
  end)
end)

-- docs/design/ui-style.md section 4, item 9, and row 4: "Minimized, only the title band and the well remain".
T.describe("Compact mode", function()
  local TEMPLATE = "MaximizeMinimizeButtonFrameTemplate"
  -- What Blizzard does to its own window with two buttons in the corner (SharedUIPanelTemplates.lua:74-88, 127-135), noted.
  local function blizzard(ctl)
    ctl.chrome = { attic = true } -- as the template comes
    for name, what in pairs({ ButtonFrameTemplateMinimizable_ShowPortrait = { "portrait", true },
      ButtonFrameTemplateMinimizable_HidePortrait = { "portrait", false },
      ButtonFrameTemplate_ShowAttic = { "attic", true }, ButtonFrameTemplate_HideAttic = { "attic", false } }) do
      ctl.api(name, function(frame) ctl.chrome[what[1]], ctl.chrome.frame = what[2], frame end)
    end
    -- The Watch view opens only out of a fight and outside instances.
    ctl.api("InCombatLockdown", function() return false end)
    ctl.api("IsInInstance", function() return ctl.inside == true, ctl.inside and "party" or "none" end)
  end
  -- What shows round the water, and how far the well lies from the window's left, top, right and bottom.
  local function look(c)
    local win, at = c.win, {}
    for _, p in ipairs(win.well.__points) do
      T.truthy(p[2] == c.frame and p[1] == p[3], "corner on corner")
      at[p[1]] = { p[4], p[5] }
    end
    return { subheader = win.subheader:IsShown(), buttonBar = win.buttonBar:IsShown(), lantern = win.lantern:IsShown(),
      grip = win.grip:IsShown(), button = win.compactButton ~= nil and win.compactButton:IsShown(),
      portrait = c.ctl.chrome.portrait, attic = c.ctl.chrome.attic,
      well = { at.TOPLEFT[1], -at.TOPLEFT[2], -at.BOTTOMRIGHT[1], at.BOTTOMRIGHT[2] } }
  end
  local FULL = { subheader = true, buttonBar = true, lantern = true, grip = true, button = true, portrait = true, attic = true,
    well = { 4, 78, 6, 26 } }
  local COMPACT = { subheader = false, buttonBar = false, lantern = false, grip = true, button = true, portrait = false,
    attic = false, well = { 4, 24, 6, 4 } }
  -- Whether an anchor is this one. (T.deepEq would walk from a frame to its parent and back for ever.)
  local function isAnchor(point, ...)
    for i = 1, 5 do if point[i] ~= select(i, ...) then return false end end
    return true
  end
  local function minimize(c) click(c.win.compactButton.MinimizeButton) end
  local function maximize(c) click(c.win.compactButton.MaximizeButton) end

  T.it("leaves the title band and the water, which takes the room, and gives everything back", function()
    local c = client({ stubs = blizzard })
    c.ctl.slash("")
    local w, h = c.frame:GetSize()
    for _ = 1, 2 do
      T.deepEq(look(c), FULL)
      minimize(c)
      T.deepEq(look(c), COMPACT)
      T.eq(c.win:IsCompact(), true)
      maximize(c)
      T.eq(c.win:IsCompact(), false)
    end
    T.deepEq(look(c), FULL)
    T.deepEq({ c.frame:GetSize() }, { w, h }, "the window keeps its size")
    T.eq(#c.ctl.errors, 0)
  end)

  local shared = client({ stubs = blizzard }) -- for the tests that leave it as they found it
  T.it("is Blizzard's own pair of buttons beside the red X, over the band that drags", function()
    local c = shared
    local made = madeWith(c, TEMPLATE)
    T.eq(#made, 1)
    T.truthy(made[1].frame == c.win.compactButton and made[1].parent == c.frame)
    T.eq(#c.win.compactButton.__points, 1)
    T.truthy(isAnchor(c.win.compactButton.__points[1], "RIGHT", c.frame.CloseButton, "LEFT", 0, 0))
    T.truthy(c.win.compactButton:GetFrameLevel() > c.win.titleBand:GetFrameLevel())
    T.eq(c.ctl.chrome.frame, c.frame, "the border with room for two buttons")
  end)

  -- Without the portrait the title has the whole width, as in Blizzard's windows without one (SharedUIPanelTemplates.lua:101-117).
  T.it("gives the title band the portrait's place", function()
    local c = shared
    local title = c.frame.TitleContainer
    local function runs(left, right) -- its last two anchors, which take the place of any before
      local n = #title.__points
      return isAnchor(title.__points[n - 1], "TOPLEFT", c.frame, "TOPLEFT", left, -1)
        and isAnchor(title.__points[n], "TOPRIGHT", c.frame, "TOPRIGHT", right, -1)
    end
    minimize(c)
    T.truthy(runs(0, 0))
    T.truthy(fills(c.win.titleBand, title), "and it still drags by all of it")
    maximize(c)
    T.truthy(runs(58, -24), "as the template has it")
  end)

  T.it("keeps the resize grip over the water, whose corner it shares", function()
    T.truthy(shared.win.grip:GetFrameLevel() > shared.frame.Inset.NineSlice:GetFrameLevel(), "the topmost of the well's own frames")
  end)

  -- ui-style.md Rule 5. The template's own scripts play 856 with no mute (SharedUIPanelTemplates.xml:1070-1095).
  T.it("plays 856 on either button, and nothing while Sounds is off; a click on one is presence", function()
    local c = client() -- which has none of Blizzard's functions for the portrait either
    local presence = {}
    c.ns.Away.Presence = function(kind) presence[#presence + 1] = kind end
    minimize(c)
    T.deepEq(c.ctl.sounds, { 856 })
    maximize(c)
    T.deepEq(c.ctl.sounds, { 856, 856 })
    T.deepEq(presence, { "click", "click" })
    c.ns.db.settings.sound = false
    minimize(c)
    maximize(c)
    T.eq(#c.ctl.sounds, 2)
  end)

  T.it("has no paused line, and shows it again after", function()
    local c = client({ stubs = blizzard })
    c.ctl.slash("")
    c.ctl.inside = true
    c.ctl.advance(1)
    step(c)
    T.eq(c.win.pausedText:IsShown(), true)
    minimize(c)
    step(c)
    T.eq(c.win.pausedText:IsShown(), false, "its place is the water's now")
    maximize(c)
    step(c)
    T.eq(c.win.pausedText:IsShown(), true)
  end)

  -- docs/design/consolidation.md:793: a saved key would need a new character schema.
  T.it("lasts for the session, whatever closes the window, and saves nothing", function()
    local c = client({ stubs = blizzard, char = { schema = 2, ui = { tank = { w = 600, h = 400, x = 10, y = -20 } } } })
    local function saved()
      local keys = {}
      for _, t in ipairs({ c.env.AzerothAquariumCharDB, c.env.AzerothAquariumCharDB.ui, c.env.AzerothAquariumCharDB.ui.tank }) do
        for k in pairs(t) do keys[#keys + 1] = tostring(k) end
      end
      table.sort(keys)
      return table.concat(keys, " ")
    end
    local before = saved()
    c.ctl.slash("")
    minimize(c)
    for how, close in pairs({ Escape = function() pressEscape(c.env) end, ["the red X"] = function() click(c.frame.CloseButton) end,
      ["/aquarium"] = function() c.ctl.slash("") end }) do
      close()
      T.eq(c.frame:IsShown(), false, how)
      c.ctl.slash("")
      T.deepEq(look(c), COMPACT, how)
    end
    dragStop(c.win.titleBand)
    T.eq(saved(), before)
    local again = client({ stubs = blizzard, account = c.ns.db, char = c.env.AzerothAquariumCharDB })
    T.eq(again.win:IsCompact(), false, "after the next login")
    T.eq(again.win.compactButton.MinimizeButton:IsShown(), true)
  end)

  local WATCH = { subheader = false, buttonBar = false, lantern = true, grip = false, button = false, portrait = true, attic = true,
    well = { 4, 60, 6, 26 } }
  T.it("steps aside for the Watch view, which looks as it always does, and comes back after it", function()
    local c = client({ stubs = blizzard })
    c.ctl.slash("")
    local function watch() c.ctl.slash("watch") end
    for _, mode in ipairs({ { minimize, COMPACT }, { maximize, FULL } }) do
      mode[1](c)
      for how, leave in pairs({ ["the lantern"] = function() click(c.win.lantern) end, Escape = function() pressEscape(c.env) end,
        ["/aquarium watch"] = watch }) do
        watch()
        T.eq(c.win:IsWatching(), true, how)
        T.deepEq(look(c), WATCH, how)
        leave()
        T.eq(c.win:IsWatching(), false, how)
        T.deepEq(look(c), mode[2], how)
        T.eq(c.frame:IsShown(), true, how)
      end
    end
    T.eq(#c.ctl.errors, 0)
  end)

  T.it("waits for the end of a Watch view that is up when it is chosen", function()
    local c = client({ stubs = blizzard })
    c.ctl.slash("")
    c.ctl.slash("watch")
    c.win:SetCompact(true)
    T.deepEq(look(c), WATCH)
    c.ctl.slash("watch")
    T.deepEq(look(c), COMPACT)
  end)

  -- Whether the client tells a frame that hides under the mouse that the mouse has left is not known here.
  T.it("takes the lantern's tooltip away with the lantern, and nobody else's", function()
    local c = client({ stubs = blizzard })
    local tooltip, owner = W.newWidget("GameTooltip", "GameTooltip", c.env.UIParent), nil
    rawset(tooltip, "SetOwner", function(_, frame) owner = frame end)
    rawset(tooltip, "IsOwned", function(_, frame) return owner == frame end)
    c.env.GameTooltip = tooltip
    c.ctl.slash("")
    minimize(c)
    c.ctl.slash("watch")
    c.win.lantern:GetScript("OnEnter")(c.win.lantern)
    T.eq(tooltip:IsShown(), true)
    click(c.win.lantern)
    T.eq(tooltip:IsShown(), false)
    tooltip:SetOwner(c.frame)
    tooltip:Show()
    c.ctl.slash("watch")
    c.ctl.slash("watch")
    T.eq(tooltip:IsShown(), true)
  end)

  -- What a client without these templates shows. Blizzard's functions are for its own window alone.
  local function without(...)
    local lacks = lacking(...)
    return client({ stubs = function(ctl) lacks(ctl); blizzard(ctl) end })
  end
  local function but(base, changes)
    local out = {}
    for k, v in pairs(base) do out[k] = v end
    for k, v in pairs(changes) do out[k] = v end
    return out
  end

  T.it("is not there on a client without its template, which loses nothing else", function()
    local c = without(TEMPLATE)
    T.eq(bootStep(c, "tank"), "ok")
    T.eq(c.win.compactButton, nil)
    local full, watch = but(FULL, { button = false }), but(WATCH, { button = false })
    full.portrait, watch.portrait = nil, nil -- never touched: the border it came with has room for one button
    c.ctl.slash("")
    T.deepEq(look(c), full)
    c.win:SetCompact(true)
    T.eq(c.win:IsCompact(), false)
    T.deepEq(look(c), full)
    c.ctl.slash("watch")
    T.deepEq(look(c), watch)
    c.ctl.slash("watch")
    T.deepEq(look(c), full)
    T.eq(#c.ctl.errors, 0)
  end)

  T.it("works in the classic dialog box too, with or without a red X", function()
    for _, x in ipairs({ true, false }) do
      local c = x and without("ButtonFrameTemplate") or without("ButtonFrameTemplate", "UIPanelCloseButtonNoScripts")
      local button = c.win.compactButton
      local place = button.__points[1]
      T.eq(#button.__points, 1)
      if x then
        T.truthy(isAnchor(place, "RIGHT", madeWith(c, "UIPanelCloseButtonNoScripts")[1].frame, "LEFT", 0, 0))
      else
        T.truthy(isAnchor(place, "TOPRIGHT", c.frame, "TOPRIGHT", -2, -2), "in its place")
      end
      c.ctl.slash("")
      minimize(c)
      T.deepEq(look(c).well, { 7, 24, 7, 7 }, "inside the box's edge")
      T.deepEq({ c.win.subheader:IsShown(), c.win.buttonBar:IsShown(), c.win.lantern:IsShown() }, { false, false, false })
      maximize(c)
      T.deepEq(look(c).well, { 7, 78, 7, 26 })
      T.eq(c.ctl.chrome.frame, nil, "it has no portrait and no attic")
      T.eq(#c.win.titleBand.__points, 1, "and its title band stays")
      T.eq(#c.ctl.errors, 0)
    end
  end)

  T.it("costs the other parts nothing when one fails, and the next open mends it", function()
    local c = client({ stubs = blizzard })
    c.ctl.slash("")
    local hide = c.win.subheader.Hide
    rawset(c.win.subheader, "Hide", function() error("no hiding", 0) end)
    T.eq(T.raises(function() minimize(c) end), "no hiding")
    T.deepEq(look(c), but(COMPACT, { subheader = true }))
    local errors = c.ns.db.capture.errors
    T.deepEq({ #errors, errors[1].where, errors[1].msg }, { 1, "Tank:compact", "no hiding" })
    rawset(c.win.subheader, "Hide", hide)
    c.ctl.slash("")
    c.ctl.slash("")
    T.deepEq(look(c), COMPACT)
  end)

  -- Codex pass 1 (major, reproduced red first): asking the button can fail, and then the view stayed on the screen.
  T.it("gives the window back from the Watch view when Blizzard's button answers nothing", function()
    local c = client({ stubs = blizzard })
    c.ctl.slash("")
    minimize(c)
    c.ctl.slash("watch")
    T.eq(c.frame:GetFrameStrata(), "HIGH")
    rawset(c.win.compactButton, "IsMinimized", function() error("no answer", 0) end)
    c.ctl.slash("watch")
    T.deepEq({ c.win:IsWatching(), c.frame:GetFrameStrata(), c.frame:IsShown() }, { false, "MEDIUM", true })
    T.deepEq(look(c), COMPACT)
  end)

  -- Codex pass 1 (minor, reproduced red first): the portrait stayed over the water, and nothing tried again.
  T.it("tells of a failure in Blizzard's own functions too, and mends it with the next open", function()
    for name, part in pairs({ ButtonFrameTemplateMinimizable_HidePortrait = "portrait", ButtonFrameTemplate_HideAttic = "attic" }) do
      local c = client({ stubs = blizzard })
      c.ctl.slash("")
      local hide = c.env[name]
      c.env[name] = function() error("not now", 0) end
      T.eq(T.raises(function() minimize(c) end), "not now")
      T.deepEq(look(c).well, COMPACT.well, "the other parts are there")
      T.eq(look(c)[part], true)
      c.env[name] = hide
      c.ctl.slash("")
      c.ctl.slash("")
      T.deepEq(look(c), COMPACT, name)
      -- Half done, then the other way at once.
      maximize(c)
      c.env[name] = function() error("not now", 0) end
      T.raises(function() minimize(c) end)
      maximize(c)
      T.deepEq(look(c), FULL, name)
    end
  end)

  -- Before this, nobody heard of it, and the red X stood in a corner made for one button until compact mode had been used.
  local function cornerFails() -- the client, and what mends it
    local broken = true
    local c = client({ stubs = function(ctl)
      blizzard(ctl)
      ctl.api("ButtonFrameTemplateMinimizable_ShowPortrait", function(frame)
        if broken then error("not now", 0) end
        ctl.chrome.portrait, ctl.chrome.frame = true, frame
      end)
    end })
    return c, function() broken = false end
  end
  T.it("tells of a failure as the window is made too, which costs it nothing else, and mends it with the next open", function()
    local c, mend = cornerFails()
    T.eq(bootStep(c, "tank"), "ok")
    local errors = c.ns.db.capture.errors
    T.deepEq({ #errors, errors[1].where, errors[1].msg }, { 1, "Tank:chrome", "not now" })
    T.deepEq(c.ctl.errors, { "not now" })
    T.truthy(c.ns.TankBar.well, "the parts that come after it are there")
    c.ctl.slash("")
    T.eq(look(c).portrait, nil, "still broken")
    for _ = 1, 2 do
      c.ctl.slash("watch")
      T.eq(c.win:IsWatching(), true)
      c.ctl.slash("watch")
    end
    mend()
    c.ctl.slash("")
    c.ctl.slash("")
    T.deepEq(look(c), FULL)
    T.eq(#c.ctl.errors, 1, "told once")
    c.ctl.chrome.portrait = nil
    c.ctl.slash("")
    c.ctl.slash("")
    T.eq(c.ctl.chrome.portrait, nil, "and done once")
  end)

  T.it("mends it without giving compact mode the portrait", function()
    local c, mend = cornerFails()
    mend()
    c.win:SetCompact(true)
    c.ctl.slash("")
    T.deepEq(look(c), COMPACT)
    maximize(c)
    T.deepEq(look(c), FULL)
  end)

  -- Before this, the window turned compact after the next Watch view, with the wrong button showing.
  T.it("stays as it was when Blizzard's button fails", function()
    for _, way in ipairs({ { "Minimize", minimize, FULL }, { "Maximize", maximize, COMPACT } }) do
      local method, press, before = unpack(way)
      local c = client({ stubs = blizzard })
      c.ctl.slash("")
      if before == COMPACT then minimize(c) end
      rawset(c.win.compactButton, method, function() error("no button", 0) end)
      T.eq(T.raises(function() press(c) end), "no button")
      T.eq(c.win:IsCompact(), before == COMPACT, method)
      T.deepEq(look(c), before)
      c.ctl.slash("watch")
      c.ctl.slash("watch")
      T.deepEq(look(c), before, "after the Watch view")
    end
  end)

  -- The window as it comes needs none of them, so they cannot cost it the Watch view.
  T.it("leaves Blizzard's functions alone while the window was never compact", function()
    local c = client({ stubs = blizzard })
    for _, name in ipairs({ "ButtonFrameTemplateMinimizable_ShowPortrait", "ButtonFrameTemplate_ShowAttic" }) do
      c.env[name] = function() error("never", 0) end
    end
    c.ctl.slash("")
    c.ctl.slash("watch")
    T.eq(c.win:IsWatching(), true)
    c.ctl.slash("watch")
    T.deepEq(look(c), FULL)
    T.eq(#c.ctl.errors, 0)
  end)
end)
