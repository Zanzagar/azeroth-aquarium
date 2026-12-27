-- What can be seen and clicked in the water: the motes that fall and the floor they lie on, the fish, the glint of a pair that
-- courts, and the shine on a fish that has just come.
-- Implements docs/design/brief.md#decided-blizzlike-ui-2026-12-01, by docs/design/ui-style.md section 4, items 5 and 10, and
-- rows 13 and 33: Blizzard's glint, tooltip and shine, and no sound at all. The rules are docs/design/gdd.md:188 (K9), :216
-- (K37), :343 and :428, and docs/design/idle-progression.md section 2.1 for a paused tank.
-- It keeps no amounts and saves nothing. What lies on the floor is ns.Living.View()'s, a mote only shows Glimmer that is
-- there already, and a click on one goes through ns.Living.Click (docs/design/living-barrel.md sections 3 to 6).
-- In citations UI/ is Blizzard's Forever source, as in ui-style.md's path keys.
-- Evidence: stub-verified only (tests/test_moteview.lua). How it looks and feels is for ui-style.md section 9's probes.
--
-- ns.MoteView.Attach(TankWindow) builds it, once. All of it stands on one frame over the fish, which feels the mouse for them
-- and hides with the window and under the Watch view.
local _, ns = ...
local Env, Kit = ns.Env, ns.Kit

local MoteView = {}
ns.MoteView = MoteView

local STAR = 131010 -- Interface\Cooldown\star4 (docs/research/wow-assets.md:213)

-- Every text of this file.
local L = {
  SIZE = "%s · %s",
  MOOD_LEFT = "%s · %s left",
  MAKES = "%s Glimmer per hour",
  CARD = "Click for its card",
  COURTING = "They are courting. Spawning arrives with R5.",
}

-- TUNABLE: numbers that no document gives. Provisional defaults.
local TUNABLE = {
  provisional = true,
  motes = 60, -- the most mote buttons. A full tank sheds far fewer in the eight seconds that one falls
  moteSize = 24, moteGrows = 3, -- a mote of 1 Glimmer, the least size for a button, and what each further one adds
  glints = 40, -- on a full floor
  glintEach = 5, -- so many Glimmer have a glint each, so that the first motes to land can be seen lying there
  glintSize = 14, -- clearly smaller than what can be clicked
  pairSize = 24, pairAlpha = 0.6, -- the courting glint: as easy to point at as a button, and softer than what can be clicked
  refreshEvery = 1, -- seconds between two looks at the view when nothing says that it has changed
}
MoteView.TUNABLE = TUNABLE

local SHINE = 1.5 -- seconds: no animation of the interface is longer (docs/design/ui-style.md:502)
local GOLDEN = (math.sqrt(5) - 1) / 2

local window
local water -- that frame
local view -- the last one
local residents = {} -- its fish on display, by id
local due = 0 -- seconds until the next look at the view
local anew = false -- whether this frame has looked, so that what the tooltip says may have changed
local ticks = 0 -- the seconds that the sim has run
-- The motes in the water, the oldest first: { button =, id =, from = its fish, value =, x =, y =, shedAt =, steps =, since = }. x
-- and y are parts of the water, where it began. shedAt: ticks when it was shed. steps: the seconds the sim has let it fall, or
-- nil until the step that shed it is over. since: those of the frames since the last step, or nil before its first frame.
local flight = {}
local spare = {} -- those out of use
local glints = {}
local lit, width = 0, 0 -- how many glints show, and for which width of the water they are placed
local heart -- the courting glint
local heartX, heartY -- its place in the water, or nil while nobody courts
local over = false -- whether the mouse is on the water, and on no mote
local told -- what the tooltip is about: a resident's id, COURTING or nil
local spot -- an empty frame on it, for the tooltip to stand beside
local COURTING = "courting"
local known -- the swimmers that were here at the last look, or nil until the saved fish have been drawn once
local changed = false -- whether others may swim here since
local shines, unlit = {}, {} -- the shines that run, { frame =, fish = its swimmer, left = seconds }, and those out of use

local guard = ns.Probe and ns.Probe.Guard or function(_, fn) return fn end
local function presence() ns.Away.Presence("click") end

-- Blizzard's glint in ADD blend (docs/design/ui-style.md section 4, item 10), in one of the client's own colours.
local function star(parent, color)
  local texture = parent:CreateTexture(nil, "ARTWORK")
  texture:SetTexture(STAR)
  texture:SetBlendMode("ADD")
  local tint = Env.resolve(color)
  if tint then texture:SetVertexColor(tint:GetRGB()) end
  return texture
end

local function put(thing, x, y)
  thing:ClearAllPoints()
  thing:SetPoint("CENTER", water, "BOTTOMLEFT", x, y)
end

-- Takes a mote out of the water. Returns whether it was there.
local function leave(mote)
  for i, one in ipairs(flight) do
    if one == mote then
      table.remove(flight, i)
      mote.button:Hide()
      spare[#spare + 1] = mote
      return true
    end
  end
  return false
end

local function newMote()
  local mote = { button = CreateFrame("Button", nil, water) }
  star(mote.button, "NORMAL_FONT_COLOR"):SetAllPoints(mote.button)
  mote.button:SetFrameLevel(water:GetFrameLevel() + 1)
  mote.button:RegisterForClicks("AnyDown") -- it falls on, so it counts where it is as the button goes down
  mote.button:SetScript("OnClick", guard("Tank:mote", function()
    presence()
    if leave(mote) then ns.Living.Click(mote.id) end
  end))
  return mote
end

local function swimmer(id)
  for _, s in ipairs(window.tank.swimmers) do if s.id == id then return s end end
end

-- LIVING_MOTES. What is shed while nobody can see it is on the floor at once.
local function onShed(list)
  if window:IsWatching() or not window.frame:IsVisible() then return ns.Living.Settle(true) end
  for _, shed in ipairs(list) do
    local s = swimmer(shed.from)
    if s then
      if #flight >= TUNABLE.motes then leave(flight[1]) end
      local mote = table.remove(spare) or newMote()
      mote.id, mote.from, mote.value, mote.x, mote.y = shed.id, shed.from, shed.value, s.x, s.y
      mote.shedAt, mote.steps, mote.since = ticks, nil, nil
      local size = TUNABLE.moteSize + (shed.value - 1) * TUNABLE.moteGrows
      mote.button:SetSize(size, size)
      flight[#flight + 1] = mote
    end
  end
end

local function within(v, half, length) return math.max(half, math.min(length - half, v)) end

-- Hears each second of the sim as it passes, just before LIVING_MOTES tells what it shed. ns.Living.Step says only how many
-- there were, when all of them are over.
local function onTick(_, sec) ticks = ticks + sec end

-- After each ns.Living.Step: the sim's seconds, by which a mote settles (Sim/Motes.lua, fly), so that what is seen in the water
-- is what a click pays for. The second that shed a mote is none of its own, but those after it are: a hitch can bring several in
-- one step (Adapters/Ticker.lua).
local function onStep()
  for i = #flight, 1, -1 do
    local mote = flight[i]
    if mote.since then mote.since = 0 end
    mote.steps = ticks - mote.shedAt
    if mote.steps >= ns.Motes.TUNABLE.flightSec then leave(mote) end
  end
end

-- The frames draw a mote on its way from one step to the next, and no farther. One that was shed outside a step has only them.
local function fall(elapsed, w, h)
  local flightSec, passed = ns.Motes.TUNABLE.flightSec, math.min(elapsed, ns.Ticker.TUNABLE.longestStep)
  if view and view.paused then passed = 0 end
  for i = #flight, 1, -1 do
    local mote = flight[i]
    if mote.since then
      mote.since = mote.since + passed
    else -- its first frame, however long that took: it begins where its fish is seen now
      local s = swimmer(mote.from) or mote
      mote.since, mote.x, mote.y = 0, s.x, s.y
    end
    if not mote.steps and mote.since > flightSec - 1e-6 then
      leave(mote)
    else
      local half, fallen = mote.button:GetHeight() / 2, mote.steps and mote.steps + math.min(mote.since, 1) or mote.since
      local start = within(mote.y * h, half, h)
      put(mote.button, within(mote.x * w, half, w), half + (start - half) * (1 - fallen / flightSec))
      mote.button:Show()
    end
  end
end

-- TUNABLE, no document says it: how many glints stand for this much Glimmer. One for each at first, then ever fewer for the
-- same, and all of them on a full floor.
local function glintsFor(glimmer, cap)
  if glimmer <= 0 then return 0 end
  local share = math.ceil(TUNABLE.glints * math.sqrt(glimmer / math.max(cap, 1)))
  return math.min(glimmer, TUNABLE.glints, math.max(TUNABLE.glintEach, share))
end

-- What the view says lies on the floor, without what is still seen falling. Each glint has a place of its own, a golden
-- section further than the one before, so they lie evenly however many there are, and none moves when another comes.
local function drawFloor(w)
  local lying = view.floor.glimmer
  for _, mote in ipairs(flight) do lying = lying - mote.value end
  local n = glintsFor(lying, view.floor.cap)
  if n == lit and w == width then return end
  lit, width = n, w
  local size = TUNABLE.glintSize
  for i = 1, math.max(n, #glints) do
    glints[i] = glints[i] or star(water, "NORMAL_FONT_COLOR")
    glints[i]:SetSize(size, size)
    put(glints[i], size / 2 + (w - size) * ((0.5 + (i - 1) * GOLDEN) % 1), size / 2)
    glints[i]:SetShown(i <= n)
  end
end

-- Where the mouse is, from the water's bottom left corner, or nothing while the client does not say. GetCursorPosition knows
-- no scale (InputUtil.GetCursorPosition: UI/Blizzard_SharedXML/InputUtil.lua:9-13).
local function mouse()
  local x, y = Env.call("GetCursorPosition")
  local left, bottom, scale = water:GetLeft(), water:GetBottom(), water:GetEffectiveScale()
  if x and left then return x / scale - left, y / scale - bottom end
end

-- The resident whose picture covers this place: the one nearest to the glass, and of two as near to it the one whose middle is
-- closer. Or nil. Every model lies over every sprite, for it is a frame on the layer whose textures the sprites are.
local function fishAt(x, y)
  local w, h = window.layer:GetSize()
  local found, deep, apart
  for _, s in ipairs(window.tank.swimmers) do
    local dx, dy, half = math.abs(s.x * w - x), math.abs(s.y * h - y), window:DrawnSize(s) / 2
    if residents[s.id] and dx <= half and dy <= half then
      local depth, distance = s.z + (window.sprites[s.id] and 2 or 0), dx * dx + dy * dy -- z goes from 0 to 1
      if not found or depth < deep or depth == deep and distance < apart then found, deep, apart = s, depth, distance end
    end
  end
  return found
end

-- The resident's card, once that window is built.
local function cardOf() return ns.ResidentCard and ns.ResidentCard.Open end

local function onClick(_, button)
  presence()
  local open, x, y = cardOf(), mouse()
  local fish = open and x and button == "LeftButton" and fishAt(x, y)
  if fish then open(fish.id) end
end

-- Looks at the view with the next frame after LIVING_CHANGED, and once a second besides, for the time that a mood has left. A
-- function of its own for TankWindow.OnFrame, so that all that moves goes on by the last view when this one fails.
local function look(elapsed)
  due, anew = due - elapsed, false
  if window:IsWatching() or due > 0 then return end
  due = TUNABLE.refreshEvery -- before the call: a view that fails is asked again a second later
  view, anew = ns.Living.View(), true
  residents = {}
  for _, row in ipairs(view.display) do residents[row.id] = row end
end

-- The glint of the pair that would spawn (docs/design/gdd.md:428), half the way from one to the other.
local function drawHeart(w, h)
  local pair = view.courting
  local a, b = pair and swimmer(pair[1]), pair and swimmer(pair[2])
  heart:SetShown(a ~= nil and b ~= nil)
  if not a or not b then
    heartX, heartY = nil, nil
    return
  end
  heartX, heartY = (a.x + b.x) / 2 * w, (a.y + b.y) / 2 * h
  put(heart, heartX, heartY)
end

-- What the mouse is on, the middle of it and how wide it is, or nothing. The glint first, for it is smaller than a fish.
local function pointed(w, h)
  local x, y = mouse()
  if not x then return end
  local half = TUNABLE.pairSize / 2
  if heartX and math.abs(heartX - x) <= half and math.abs(heartY - y) <= half then
    return COURTING, heartX, heartY, TUNABLE.pairSize
  end
  local s = fishAt(x, y)
  if s then return s.id, s.x * w, s.y * h, window:DrawnSize(s) end
end

local function tell(tooltip)
  if told == COURTING then return Env.call("GameTooltip_AddNormalLine", tooltip, L.COURTING) end
  local fish = residents[told]
  local quality, mood = CreateColor(Kit.QualityColor(fish.q)), Kit.MoodWord(fish.mood)
  Env.call("GameTooltip_SetTitle", tooltip, fish.name or Env.itemName(fish.item), quality)
  Env.call("GameTooltip_AddColoredLine", tooltip, Kit.QualityWord(fish.q), quality)
  Env.call("GameTooltip_AddHighlightLine", tooltip, L.SIZE:format(ns.Resident.GRADES[fish.grade], Kit.Weight(fish.w)))
  Env.call("GameTooltip_AddNormalLine", tooltip, fish.moodLeft and L.MOOD_LEFT:format(mood, Kit.Ago(fish.moodLeft)) or mood)
  Env.call("GameTooltip_AddNormalLine", tooltip, L.MAKES:format(Kit.Number(fish.perHour)))
  if cardOf() then Env.call("GameTooltip_AddInstructionLine", tooltip, L.CARD) end
end

local function hush()
  if told then Kit.Tip(spot) end
  told = nil
end

local function hover(w, h)
  local what, x, y, size
  if over then what, x, y, size = pointed(w, h) end
  if not what then return hush() end
  spot:SetSize(size, size)
  put(spot, x, y) -- the tooltip goes along
  if what ~= told or anew then
    told = what
    Kit.Tip(spot, tell)
  end
end

-- Blizzard's shine (docs/design/ui-style.md row 33) runs round its frame until it is stopped, at any size (UI/
-- Blizzard_AnimatedShine/Shared/AnimatedShine.lua:17-52). Its place is the fish itself while no fish wears a badge.
local function newShine()
  local frame = Kit.Make("Frame", nil, water, "AnimatedShineTemplate")
  return frame and { frame = frame }
end

local function endShine(i)
  local one = table.remove(shines, i)
  one.frame:Stop()
  one.frame:Hide()
  unlit[#unlit + 1] = one
end

local function putShine(one, w, h)
  local fish = one.fish
  local size = window:DrawnSize(fish)
  one.frame:SetSize(size, size)
  put(one.frame, fish.x * w, fish.y * h)
end

local function shine(fish, w, h)
  local one = table.remove(unlit) or newShine()
  if not one then return end
  one.fish, one.left = fish, SHINE
  putShine(one, w, h)
  one.frame:Show()
  one.frame:Start()
  shines[#shines + 1] = one
end

local function stepShines(elapsed, w, h)
  for i = #shines, 1, -1 do
    local one = shines[i]
    one.left = one.left - elapsed
    if one.left < 1e-6 or swimmer(one.fish.id) ~= one.fish then endShine(i) else putShine(one, w, h) end
  end
end

-- Finds who has come since the last look: Tank:Sync lets a new swimmer down from the surface. Each shines, unless nobody would
-- see it (no w and h). A closed window draws no frame, so who came meanwhile swims down, and shines, when it opens.
local function meet(w, h)
  if not window.tank.synced then return end
  local here = {}
  for _, s in ipairs(window.tank.swimmers) do
    here[s] = true
    if w and known and not known[s] then shine(s, w, h) end
  end
  known, changed = here, false
end

-- The window has closed, or the Watch view has opened: what was still falling is on the floor now. The sim's own count of it would
-- stand still in a pause, and Sweep would go on waiting for motes that nobody sees.
local function clear()
  while flight[1] do leave(flight[1]) end
  ns.Living.Settle()
  while shines[1] do endShine(1) end
  hush()
  over, due = false, 0 -- a hidden frame may never hear that the mouse has left
end

local function draw(elapsed, w, h)
  if window:IsWatching() then -- it only displays the tank
    if changed then meet() end
    return
  end
  water:Show()
  fall(elapsed, w, h)
  if not view then return end
  drawFloor(w)
  drawHeart(w, h)
  stepShines(elapsed, w, h)
  if changed then meet(w, h) end
  hover(w, h)
end

function MoteView.Attach(tankWindow)
  window = tankWindow
  water = CreateFrame("Frame", nil, window.layer)
  water:SetAllPoints(window.layer)
  water:SetFrameLevel(window.layer:GetFrameLevel() + 2) -- over every model, under the well's shadow (UI/TankWindow.lua)
  water:EnableMouse(true)
  water:SetScript("OnMouseDown", guard("Tank:water", onClick))
  water:SetScript("OnEnter", function() over = true end)
  water:SetScript("OnLeave", function() over = false end)
  spot = CreateFrame("Frame", nil, water)
  heart = star(water, "HIGHLIGHT_FONT_COLOR") -- white, because the gold ones are Glimmer
  heart:SetSize(TUNABLE.pairSize, TUNABLE.pairSize)
  heart:SetAlpha(TUNABLE.pairAlpha)
  heart:Hide()
  ns.bus:On("LIVING_MOTES", onShed)
  hooksecurefunc(ns.Game, "Tick", onTick)
  hooksecurefunc(ns.Living, "Step", onStep)
  ns.bus:On("LIVING_CHANGED", function() due, changed = 0, true end)
  meet()
  window.frame:HookScript("OnHide", clear)
  hooksecurefunc(window, "EnterWatch", function()
    if not window:IsWatching() then return end
    water:Hide()
    clear()
  end)
  window.OnFrame(look)
  window.OnFrame(draw)
end
