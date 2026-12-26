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
    "PanelDragBarTemplate", "SquareIconButtonTemplate" }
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
