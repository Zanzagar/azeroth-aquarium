-- Hybrid-look renderer (docs/design/owner-forks.md#decided-fish-look-2026-12-01): tank swimmers drawn
-- as real creature models, behind a switch, so a client session can compare them with the 2D icon
-- sprites. Stub-verified only: every client fact below that no test can prove carries a
-- "needs client probe" note.
local _, ns = ...

local Renderer3D = {}
ns.Renderer3D = Renderer3D

local tan, sqrt = math.tan, math.sqrt

Renderer3D.FOV = 0.6       -- radians: little perspective, as in Curator's cards (0.45) and cinematic (0.6)
Renderer3D.UNITS_TALL = 10 -- the tank's height in world units on the actor plane (x = 0)
-- Sign of world y toward screen right, for the camera at (-D, 0, 0) looking along +x with z up.
-- Right-handed z-up frame: right = forward x up = (1,0,0) x (0,0,1) = (0,-1,0). Needs client probe.
Renderer3D.SCREEN_RIGHT_Y = -1

-- The screen extent, in pixels, that the camera's field of view spans: the scene's diagonal, the
-- rule a working Forever addon uses and then recalibrates (Curator UI/Card.lua:136-144,
-- UI/Cinematic.lua:2014-2024). Needs client probe: if fish at the tank's edges stop short of the
-- glass, or pass it, the client spans a different extent (try the height).
function Renderer3D.FovSpan(w, h)
  return sqrt(w * w + h * h)
end

-- Distance of the camera from the actor plane, so that the tank's height (UNITS_TALL world units)
-- fills the scene's height h. At distance D the view spans 2*D*tan(fov/2) units across FovSpan
-- pixels, so units per pixel = 2*D*tan(fov/2) / span; setting that to UNITS_TALL / h gives D.
function Renderer3D.CameraDistance(w, h, fov)
  fov = fov or Renderer3D.FOV
  return Renderer3D.UNITS_TALL * Renderer3D.FovSpan(w, h) / (2 * h * tan(fov / 2))
end

-- Tank coordinates (x, y in [0,1], y = 0 the floor) to a point on the actor plane: x = 0, screen
-- left/right is y, up is z, and (0.5, 0.5) is the scene's centre.
function Renderer3D.ToScene(x, y, w, h)
  local unitsPerPx = Renderer3D.UNITS_TALL / h
  return 0, Renderer3D.SCREEN_RIGHT_Y * (x - 0.5) * w * unitsPerPx, (y - 0.5) * Renderer3D.UNITS_TALL
end

-- Actor yaw that faces screen right. An actor faces +x at yaw 0 (Curator UI/Card.lua:174-175) and yaw
-- turns +x toward +y (Blizzard_SharedXML/Vector3D.lua:68-72), so screen right (SCREEN_RIGHT_Y * y) is
-- a quarter turn. Needs client probe, with SCREEN_RIGHT_Y.
Renderer3D.FACE_RIGHT_YAW = Renderer3D.SCREEN_RIGHT_Y * math.pi / 2
-- PlayerModel:SetFacing that faces screen right: 0 faces the viewer and positive turns toward screen
-- right (Podium.lua:3304 turns its left-hand model +0.4 toward the centre; Curator
-- UI/CrateCard.lua:824-830 feeds one yaw to both an actor and a model). Needs client probe.
Renderer3D.MODEL_FACE_RIGHT = math.pi / 2

-- facing: the swimmer's +1 (right) or -1 (left); yawOffset: the body's own turn (Data/Visuals.lua).
function Renderer3D.SceneYaw(facing, yawOffset)
  return (facing < 0 and -1 or 1) * Renderer3D.FACE_RIGHT_YAW + (yawOffset or 0)
end

function Renderer3D.ModelFacing(facing, yawOffset)
  return (facing < 0 and -1 or 1) * Renderer3D.MODEL_FACE_RIGHT + (yawOffset or 0)
end

-- A fish's size as a fraction of the tank's short side: nearer fish (smaller z) draw larger. The
-- same rule sizes the 2D sprites, so both looks put the same fish in the same box.
function Renderer3D.SlotFraction(z)
  return 0.10 + 0.06 * (1 - z)
end

-- Actor scale for a resolved look (Data/Visuals.lua: scale relative to the standard fish, the body's
-- native extent, its display's CreatureModelScale) so the body spans its slot. Assumes the client
-- applies CreatureModelScale to an actor loaded by display ID (needs client probe; if not, set the
-- body's Visuals.CDI_SCALE entries to 1).
function Renderer3D.ActorScale(look, z, w, h)
  local slotUnits = Renderer3D.SlotFraction(z) * math.min(w, h) * Renderer3D.UNITS_TALL / h
  return slotUnits * look.scale / (look.extent * look.cdi)
end

-- Back ends -----------------------------------------------------------------------------------------
-- Two ways to draw the same swimmers, behind one interface:
--   r = Renderer3D.new(parent, { mode = "scene" | "models", cap = n })
--   r:BeginFrame(elapsed, w, h)  once per frame, with the water layer's size
--   r:Draw(swimmer) -> bool      true when a model shows the swimmer this frame; false means the caller
--                                draws the 2D sprite (no body fits, still loading, failed, or capped)
--   r:EndFrame()                 returns the models of swimmers not drawn this frame to the pool
--   r:ReleaseAll()               returns every model to the pool (mode switch, window hidden)
--   r:SetCap(n)                  at most n models at once (default DEFAULT_CAP); the rest keep sprites
--   r:Stats()                    { created, active, free } widget counts
-- A widget is shown while its model loads (a hidden one may never load) but parked out of sight.
-- A body that has not loaded after LOAD_TIMEOUT seconds of frames gives way to its sprite, and its
-- display is not asked for again until the next ReleaseAll. A swimmer keeps its model until it
-- leaves, so the cap never makes a fish flicker between looks.
Renderer3D.DEFAULT_CAP = 12
Renderer3D.LOAD_TIMEOUT = 5
local MAX_WAIT_STEP = 0.5 -- one long frame (often the load itself) counts at most this much

local Base = {}
Base.__index = Base

local Scene = setmetatable({}, { __index = Base })
Scene.__index = Scene

local Models = setmetatable({}, { __index = Base })
Models.__index = Models

function Renderer3D.new(parent, opts)
  opts = opts or {}
  local class = (opts.mode == "scene" and Scene) or (opts.mode == "models" and Models)
  assert(class, "Renderer3D.new: mode must be 'scene' or 'models'")
  local r = setmetatable({ parent = parent, mode = opts.mode, slots = {}, free = {}, created = 0, active = 0,
    failed = {}, seq = 0, frameNo = 0, dt = 0, w = 1, h = 1 }, class)
  r:Init()
  r:SetCap(opts.cap)
  return r
end

-- n: a finite whole number of models (0 = sprites only); anything else restores DEFAULT_CAP.
-- Lowering the cap returns the most recently taken models first.
function Base:SetCap(n)
  n = tonumber(n)
  if not n or n < 0 or n ~= math.floor(n) or n == math.huge then n = Renderer3D.DEFAULT_CAP end
  self.cap = n
  while self.active > n do
    local newestID, newestSeq
    for id, slot in pairs(self.slots) do
      if not newestSeq or slot.seq > newestSeq then newestID, newestSeq = id, slot.seq end
    end
    self:Release(newestID)
  end
end

function Base:BeginFrame(elapsed, w, h)
  self.frameNo, self.dt, self.w, self.h = self.frameNo + 1, elapsed or 0, w, h
  self:Prepare(w, h)
end

function Base:Draw(s)
  local slot = self.slots[s.id]
  if not slot then
    if self.active >= self.cap then return false end
    local look = ns.Visuals.Resolve(s)
    if not look or self.failed[look.displayID] then return false end
    slot = self:Acquire(s.id, look)
    if not slot then return false end
  end
  slot.frame = self.frameNo
  if not slot.loaded then
    if not self:IsLoaded(slot) then
      slot.wait = slot.wait + math.min(self.dt, MAX_WAIT_STEP)
      if slot.wait > Renderer3D.LOAD_TIMEOUT then
        self.failed[slot.look.displayID] = true
        self:Release(s.id)
      else
        self:Park(slot)
      end
      return false
    end
    slot.loaded = true
    self:OnLoaded(slot)
  end
  self:Place(slot, s)
  return true
end

function Base:EndFrame()
  for id, slot in pairs(self.slots) do
    if slot.frame ~= self.frameNo then self:Release(id) end
  end
end

-- Returns nil when the client will not make another widget (the swimmer keeps its sprite).
function Base:Acquire(id, look)
  local widget = table.remove(self.free)
  if not widget then
    widget = self:Create()
    if not widget then return nil end
    self.created = self.created + 1
  end
  self.seq = self.seq + 1
  local slot = { widget = widget, look = look, loaded = false, wait = 0, seq = self.seq }
  self.slots[id] = slot
  self.active = self.active + 1
  self:Load(slot)
  return slot
end

function Base:Release(id)
  local slot = self.slots[id]
  if not slot then return end
  self.slots[id] = nil
  self.active = self.active - 1
  self:Clear(slot.widget)
  self.free[#self.free + 1] = slot.widget
end

function Base:ReleaseAll()
  for id in pairs(self.slots) do self:Release(id) end
  self.failed = {}
end

function Base:Stats()
  return { created = self.created, active = self.active, free = #self.free }
end

function Base:WidgetFor(id)
  local slot = self.slots[id]
  return slot and slot.widget
end

-- Scene: one ModelScene over the water layer, one pooled actor per swimmer. The camera sits at
-- (-D, 0, 0) looking along +x (Blizzard's orbit-camera maths at yaw 0:
-- Blizzard_SharedXML/Shared/ModelSceneCameras/OrbitCameraMixin.lua:574-577 with Vector3D.lua:68-72).
local LIGHT_DIRECTIONAL = 0 -- Enum.ModelLightType.Directional (FrameAPIModelSceneFrameSharedDocumentation.lua:13)

function Scene:Init()
  local scene = CreateFrame("ModelScene", nil, self.parent)
  scene:SetAllPoints(self.parent)
  scene:EnableMouse(false) -- clicks fall through to the window, which drags
  pcall(scene.SetCameraNearClip, scene, 0.05)
  pcall(scene.SetCameraFarClip, scene, 4000)
  pcall(scene.SetCameraFieldOfView, scene, Renderer3D.FOV)
  pcall(scene.SetCameraOrientationByYawPitchRoll, scene, 0, 0, 0)
  pcall(scene.SetAllowOverlappedModels, scene, true)
  -- One light for every fish, from the front, a little from the upper left (Curator lights its
  -- scenes this way for a camera on the other side: UI/Card.lua:101-106,334-344).
  local lx, ly, lz = 1, Renderer3D.SCREEN_RIGHT_Y * 0.45, -0.55
  local len = sqrt(lx * lx + ly * ly + lz * lz)
  local lightType = (Enum and Enum.ModelLightType and Enum.ModelLightType.Directional) or LIGHT_DIRECTIONAL
  pcall(scene.SetLightVisible, scene, true)
  pcall(scene.SetLightType, scene, lightType)
  pcall(scene.SetLightDirection, scene, lx / len, ly / len, lz / len)
  pcall(scene.SetLightAmbientColor, scene, 0.62, 0.72, 0.78)
  pcall(scene.SetLightDiffuseColor, scene, 0.85, 0.85, 0.8)
  self.scene = scene
end

function Scene:Prepare(w, h)
  if w == self.camW and h == self.camH then return end
  self.camW, self.camH = w, h
  self.distance = Renderer3D.CameraDistance(w, h)
  pcall(self.scene.SetCameraPosition, self.scene, -self.distance, 0, 0)
end

-- CreateActor's client docs list no return; working code takes the first return and tries no
-- template, then "ModelSceneActorTemplate" (docs/research/forever-api.md:208).
function Scene:Create()
  for _, template in ipairs({ false, "ModelSceneActorTemplate" }) do
    local ok, actor = pcall(self.scene.CreateActor, self.scene, nil, template or nil)
    if ok and actor then
      -- Turn and place the model about its middle: some fish boxes sit well off their origin (the
      -- small fish's by ~2 units). Blizzard_SharedXML/ModelSceneActorMixin.lua:6; NodeSight
      -- SparkleWindow.lua:820.
      pcall(actor.SetUseCenterForOrigin, actor, true, true, true)
      return actor
    end
  end
end

local NO_TINT = {}

-- Every load sets every look channel the back end uses, so nothing carries over from the pool.
function Scene:Load(slot)
  local actor, look = slot.widget, slot.look
  pcall(actor.SetModelByCreatureDisplayID, actor, look.displayID)
  -- An actor has no light or glow of its own (docs/research/README.md:140): desaturation only.
  pcall(actor.SetDesaturation, actor, (look.tint or NO_TINT).desaturation or 0)
  actor:Show()
end

function Scene:IsLoaded(slot)
  local actor = slot.widget
  local ok, loaded = pcall(actor.IsLoaded, actor)
  return ok and loaded == true
end

function Scene:OnLoaded(slot)
  pcall(slot.widget.SetAnimation, slot.widget, slot.look.swimAnim)
end

-- Behind the camera while it loads.
function Scene:Park(slot)
  slot.widget:SetPosition(-2 * self.distance, 0, 0)
end

function Scene:Place(slot, s)
  local actor = slot.widget
  actor:SetPosition(Renderer3D.ToScene(s.x, s.y, self.w, self.h))
  actor:SetYaw(Renderer3D.SceneYaw(s.facing, slot.look.yaw))
  actor:SetScale(Renderer3D.ActorScale(slot.look, s.z, self.w, self.h))
end

function Scene:Clear(actor)
  pcall(actor.ClearModel, actor)
  actor:Hide()
end

-- Models: one pooled PlayerModel per swimmer inside the water layer, which clips its children
-- (FlightMinigames clips a PlayerModel this way: docs/research/forever-api.md:212).
Renderer3D.MODEL_PAD = 1.5 -- a PlayerModel frames its model with margins; box size vs the sprite's. Needs client probe
local PARK = -100000       -- pending PlayerModels wait far outside the clipped water layer

function Models:Init() end

function Models:Prepare() end

function Models:Create()
  local m = CreateFrame("PlayerModel", nil, self.parent)
  m:EnableMouse(false)
  pcall(m.UseModelCenterToTransform, m, true) -- turn about its middle (Curator UI/CrateCard.lua:891)
  return m
end

-- A PlayerModel:SetLight light (SharedScriptObjectModelLightDocumentation.lua: ModelLight), lit
-- from the front and above like the bench's tint panel (Capture/Bench.lua tintLight).
local function modelLight(r, g, b)
  return { omnidirectional = false, point = CreateVector3D(-1, 0, -0.5), ambientIntensity = 1,
    ambientColor = CreateColor(r, g, b), diffuseIntensity = 1, diffuseColor = CreateColor(r, g, b) }
end

function Models:Load(slot)
  local m, tint = slot.widget, slot.look.tint or NO_TINT
  pcall(m.SetDisplayInfo, m, slot.look.displayID)
  pcall(m.SetDesaturation, m, tint.desaturation or 0)
  pcall(m.SetGlow, m, tint.glow or 0)
  if tint.light then
    pcall(m.SetLight, m, true, modelLight(tint.light[1], tint.light[2], tint.light[3]))
  else
    -- Disabled: the client's own lighting (Curator UI/Card.lua:725-726 restores it this way).
    pcall(m.SetLight, m, false, modelLight(1, 1, 1))
  end
  m:Show()
end

-- A PlayerModel has no IsLoaded; its model file ID appears once the display resolves
-- (Capture/Probe.lua TestModels reads it the same way).
function Models:IsLoaded(slot)
  local m = slot.widget
  local ok, file = pcall(m.GetModelFileID, m)
  return ok and type(file) == "number" and file ~= 0
end

function Models:OnLoaded(slot)
  pcall(slot.widget.SetAnimation, slot.widget, slot.look.swimAnim)
end

function Models:Park(slot)
  local m = slot.widget
  m:ClearAllPoints()
  m:SetPoint("CENTER", self.parent, "BOTTOMLEFT", PARK, PARK)
end

function Models:Place(slot, s)
  local m, w, h = slot.widget, self.w, self.h
  local size = math.min(w, h) * Renderer3D.SlotFraction(s.z) * slot.look.scale * Renderer3D.MODEL_PAD
  m:SetSize(size, size)
  m:ClearAllPoints()
  m:SetPoint("CENTER", self.parent, "BOTTOMLEFT", s.x * w, s.y * h)
  m:SetFacing(Renderer3D.ModelFacing(s.facing, slot.look.yaw))
end

function Models:Clear(m)
  pcall(m.ClearModel, m)
  m:Hide()
end
