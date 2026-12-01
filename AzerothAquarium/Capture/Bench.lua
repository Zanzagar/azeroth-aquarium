-- Client probe: render-cost benchmark and tint check for the hybrid look
-- (docs/design/owner-forks.md#decided-fish-look-2026-12-01, which is conditional on this check).
-- /aquarium bench runs, in a visible test window, for STAGE_SECONDS each:
--   a baseline; then 5, 15 and 30 actors in one ModelScene; then 5, 15 and 30 separate
--   PlayerModels; then a tint panel (normal, desaturated, red and blue light, glow, fog).
-- It records frame rate (GetFramerate) and this addon's per-tick cost (C_AddOnProfiler) per stage
-- into AzerothAquariumDB.capture.meta.bench. The tint panel is for the owner's eyes; the results
-- record only that it ran.
--
-- Screenshots: the owner allowed exactly 2 per run (docs/design/brief.md#decided-bench-screenshots-2026-12-01),
-- one at the 30-actor ModelScene stage and one at the tint panel, each taken once that stage's models
-- report loaded or SHOT_WAIT seconds have passed. meta.bench.screens records when (GetServerTime and the
-- local date, to pick out exactly those files) and the client's SCREENSHOT_SUCCEEDED or _FAILED answer.
local _, ns = ...
local Env = ns.Env

local Bench = {}
ns.Bench = Bench

Bench.STAGE_SECONDS = 5
Bench.MAX_SCREENSHOTS = 2
Bench.SHOT_WAIT = 3
Bench.STAGES = {
  { kind = "baseline", n = 0, label = "baseline (no models)" },
  { kind = "scene", n = 5, label = "5 actors in one ModelScene" },
  { kind = "scene", n = 15, label = "15 actors in one ModelScene" },
  { kind = "scene", n = 30, label = "30 actors in one ModelScene", shot = "scene30" },
  { kind = "models", n = 5, label = "5 separate PlayerModels" },
  { kind = "models", n = 15, label = "15 separate PlayerModels" },
  { kind = "models", n = 30, label = "30 separate PlayerModels (some cross the edge: are they clipped?)" },
  { kind = "tint", n = 6, label = "TINT CHECK: normal / gray / red light / blue light / glow / fog. Do they look different?",
    shot = "tint" },
}

local W, H = 640, 420
local CAMERA_DISTANCE = 22 -- camera at (-D, 0, 0) looking along +x (Blizzard's orbit-camera convention)

local function profilerMs()
  local metric = (Enum and Enum.AddOnProfilerMetric and Enum.AddOnProfilerMetric.RecentAverageTime) or 1
  return Env.call("C_AddOnProfiler.GetAddOnMetric", ns.name, metric)
end

function Bench:EnsureFrame()
  if self.frame then return self.frame end
  local f = CreateFrame("Frame", "AzerothAquariumBenchFrame", UIParent, "BackdropTemplate")
  f:SetSize(W, H)
  f:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
  f:SetFrameStrata("DIALOG")
  f:SetClipsChildren(true)
  f:SetBackdrop({ edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border", edgeSize = 24,
    insets = { left = 6, right = 6, top = 6, bottom = 6 } })
  local bg = f:CreateTexture(nil, "BACKGROUND")
  bg:SetPoint("TOPLEFT", f, "TOPLEFT", 7, -7)
  bg:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -7, 7)
  bg:SetColorTexture(0.03, 0.12, 0.22, 1)
  local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  title:SetPoint("TOP", f, "TOP", 0, -12)
  title:SetText("Azeroth Aquarium: model benchmark (please wait, about 40 s)")
  local status = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  status:SetPoint("BOTTOM", f, "BOTTOM", 0, 12)
  self.status = status

  local scene = CreateFrame("ModelScene", nil, f)
  scene:SetPoint("TOPLEFT", f, "TOPLEFT", 8, -30)
  scene:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -8, 30)
  pcall(scene.SetCameraNearClip, scene, 0.05)
  pcall(scene.SetCameraFarClip, scene, 4000)
  pcall(scene.SetCameraFieldOfView, scene, 0.9)
  pcall(scene.SetCameraPosition, scene, -CAMERA_DISTANCE, 0, 0)
  pcall(scene.SetCameraOrientationByYawPitchRoll, scene, 0, 0, 0)
  self.scene = scene
  self.actors, self.models, self.labels = {}, {}, {}
  f:RegisterEvent("SCREENSHOT_SUCCEEDED")
  f:RegisterEvent("SCREENSHOT_FAILED")
  f:SetScript("OnEvent", function(_, event) self:OnScreenshot(event) end)
  f:Hide()
  self.frame = f
  return f
end

-- The client's answer to our oldest unanswered shot; a screenshot the player takes is not ours.
function Bench:OnScreenshot(event)
  local results = self.results
  if not results then return end
  for _, s in ipairs(results.screens) do
    if s.result == "pending" then
      s.result = event
      s.answeredAfter = math.floor((Env.now() - s.gt) * 1000 + 0.5) / 1000
      if self.capture then self.capture:SetMeta("bench", results) end
      return
    end
  end
end

function Bench:HideAll()
  for _, a in ipairs(self.actors) do pcall(a.Hide, a) end
  for _, m in ipairs(self.models) do m:Hide() end
  for _, l in ipairs(self.labels) do l:Hide() end
end

function Bench:Actor(i)
  local a = self.actors[i]
  if a then return a end
  local ok, actor = pcall(self.scene.CreateActor, self.scene)
  if not ok or not actor then return nil end
  self.actors[i] = actor
  return actor
end

function Bench:Model(i)
  local m = self.models[i]
  if m then return m end
  m = CreateFrame("PlayerModel", nil, self.frame)
  self.models[i] = m
  return m
end

function Bench:Label(i)
  local l = self.labels[i]
  if l then return l end
  l = self.frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  self.labels[i] = l
  return l
end

local function tintLight(r, g, b)
  return { omnidirectional = false, point = CreateVector3D(-1, 0, -0.5), ambientIntensity = 1,
    ambientColor = CreateColor(r, g, b), diffuseIntensity = 1, diffuseColor = CreateColor(r, g, b) }
end

local TINTS = {
  { label = "normal" },
  { label = "gray", apply = function(m) m:SetDesaturation(1) end },
  { label = "red light", apply = function(m) m:SetLight(true, tintLight(1, 0.25, 0.25)) end },
  { label = "blue light", apply = function(m) m:SetLight(true, tintLight(0.3, 0.5, 1)) end },
  { label = "glow", apply = function(m) m:SetGlow(1) end },
  { label = "fog", apply = function(m) m:SetFogColor(0.2, 1, 0.6); m:SetFogNear(0); m:SetFogFar(2) end },
}

function Bench:SetupStage(stage)
  self:HideAll()
  local id = ns.BENCH_DISPLAY_ID
  if stage.kind == "scene" then
    for i = 1, stage.n do
      local a = self:Actor(i)
      if a then
        pcall(a.SetModelByCreatureDisplayID, a, id)
        pcall(a.SetAnimation, a, 0)
        pcall(a.Show, a)
      end
    end
  elseif stage.kind == "models" then
    for i = 1, stage.n do
      local m = self:Model(i)
      m:SetSize(96, 72)
      pcall(m.SetDisplayInfo, m, id)
      pcall(m.SetDesaturation, m, 0)
      pcall(m.SetGlow, m, 0)
      m:Show()
    end
  elseif stage.kind == "tint" then
    for i, tint in ipairs(TINTS) do
      local m = self:Model(i)
      m:SetSize(96, 96)
      m:ClearAllPoints()
      m:SetPoint("CENTER", self.frame, "LEFT", 60 + (i - 1) * 104, 10)
      pcall(m.SetDisplayInfo, m, id)
      if tint.apply then pcall(tint.apply, m) end
      m:Show()
      local l = self:Label(i)
      l:ClearAllPoints()
      l:SetPoint("TOP", m, "BOTTOM", 0, -2)
      l:SetText(tint.label)
      l:Show()
    end
  end
end

function Bench:Animate(stage, t)
  if stage.kind == "scene" then
    local cols = math.ceil(math.sqrt(stage.n * 1.6))
    for i = 1, stage.n do
      local a = self.actors[i]
      if a then
        local col, row = (i - 1) % cols, math.floor((i - 1) / cols)
        local y = (col - (cols - 1) / 2) * 2.2 + math.sin(t * 0.8 + i) * 0.6
        local z = (row - 2) * 1.6 + math.cos(t * 0.6 + i) * 0.3
        pcall(a.SetPosition, a, 0, y, z)
        pcall(a.SetYaw, a, math.cos(t * 0.8 + i) > 0 and math.pi / 2 or -math.pi / 2)
      end
    end
  elseif stage.kind == "models" then
    local cols = 6
    for i = 1, stage.n do
      local m = self.models[i]
      local col, row = (i - 1) % cols, math.floor((i - 1) / cols)
      local x = 40 + col * 110 + math.sin(t + i) * 30
      local y = -50 - row * 70 + math.cos(t * 0.7 + i) * 12
      m:ClearAllPoints()
      m:SetPoint("TOPLEFT", self.frame, "TOPLEFT", x, y)
    end
  end
end

-- How many of a stage's models report loaded.
function Bench:Loaded(stage)
  local loaded = 0
  if stage.kind == "scene" then
    for i = 1, stage.n do
      local a = self.actors[i]
      local ok, isLoaded = false, false
      if a and a.IsLoaded then ok, isLoaded = pcall(a.IsLoaded, a) end
      if ok and isLoaded then loaded = loaded + 1 end
    end
  elseif stage.kind == "models" or stage.kind == "tint" then
    for i = 1, stage.n do
      local m = self.models[i]
      local ok, fileID = pcall(m.GetModelFileID, m)
      if ok and fileID and fileID ~= 0 then loaded = loaded + 1 end
    end
  end
  return loaded
end

function Bench:Run(capture, onDone)
  if self.running then return false end
  self:EnsureFrame()
  self.running = true
  local results = { display = ns.BENCH_DISPLAY_ID, seconds = Bench.STAGE_SECONDS, stages = {}, screens = {} }
  self.results, self.capture = results, capture
  local stageIndex, stageT, t, samples, sum, minFps = 0, 0, 0, 0, 0, math.huge
  local shots, shotThisStage = 0, false
  local frame = self.frame

  local function stop()
    frame:SetScript("OnUpdate", nil)
    self:HideAll()
    frame:Hide()
    self.running = false
  end

  local function startStage()
    stageIndex = stageIndex + 1
    local stage = Bench.STAGES[stageIndex]
    if not stage then
      stop()
      capture:SetMeta("bench", results)
      if onDone then onDone(results) end
      return
    end
    stageT, samples, sum, minFps, shotThisStage = 0, 0, 0, math.huge, false
    self:SetupStage(stage)
    self.status:SetText(("Stage %d/%d: %s"):format(stageIndex, #Bench.STAGES, stage.label))
  end

  local function endStage()
    local stage = Bench.STAGES[stageIndex]
    results.stages[#results.stages + 1] = {
      kind = stage.kind, n = stage.n,
      fpsAvg = samples > 0 and (sum / samples) or nil,
      fpsMin = minFps ~= math.huge and minFps or nil,
      addonMs = profilerMs(), loaded = self:Loaded(stage),
    }
  end

  -- At most MAX_SCREENSHOTS a run, one per stage that asks, once its models load or SHOT_WAIT passes.
  local function maybeShoot(stage)
    if not stage.shot or shotThisStage or shots >= Bench.MAX_SCREENSHOTS then return end
    local loaded = self:Loaded(stage)
    if loaded < stage.n and stageT < Bench.SHOT_WAIT then return end
    shotThisStage, shots = true, shots + 1
    local present = type(Env.resolve("Screenshot")) == "function"
    results.screens[#results.screens + 1] = { stage = stage.shot, n = stage.n, loaded = loaded,
      waited = math.floor(stageT * 1000 + 0.5) / 1000, gt = Env.now(), at = Env.call("GetServerTime"),
      date = Env.call("date", "%Y-%m-%d %H:%M:%S"), result = present and "pending" or "no Screenshot()" }
    Env.call("Screenshot")
    capture:SetMeta("bench", results)
  end

  local function tick(elapsed)
    t, stageT = t + elapsed, stageT + elapsed
    local fps = Env.call("GetFramerate")
    if type(fps) == "number" then
      samples, sum = samples + 1, sum + fps
      if fps < minFps then minFps = fps end
    end
    local stage = Bench.STAGES[stageIndex]
    self:Animate(stage, t)
    maybeShoot(stage)
    if stageT >= Bench.STAGE_SECONDS then
      endStage()
      startStage()
    end
  end

  frame:Show()
  startStage()
  -- An error here would repeat every frame: record it once, stop the run, and raise it unchanged.
  frame:SetScript("OnUpdate", function(_, elapsed)
    local ok, err = pcall(tick, elapsed)
    if not ok then
      stop()
      if ns.Probe then ns.Probe.RecordError("Bench:OnUpdate", err) end
      error(err, 0)
    end
  end)
  return true
end
