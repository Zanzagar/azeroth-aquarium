-- Pure swim motion for tank creatures. Coordinates are normalised: x,y in [0,1] (y=0 is the tank
-- floor), z in [0,1] is depth (0 = front glass). Deterministic given the injected rng.
local _, ns = ...

local Motion = {}
ns.Motion = Motion

local sqrt, abs, min, max = math.sqrt, math.abs, math.min, math.max

-- Movement styles: depth band, cruise speed (tank-widths per second), how long it idles at a
-- waypoint, and dart behaviour. Species data picks a style by name.
Motion.STYLES = {
  midwater = { yMin = 0.25, yMax = 0.85, speed = 0.10, accel = 0.35, idleMin = 0.2, idleMax = 1.2, dartChance = 0.05 },
  bottom   = { yMin = 0.04, yMax = 0.22, speed = 0.06, accel = 0.25, idleMin = 0.8, idleMax = 3.0, dartChance = 0.02 },
  surface  = { yMin = 0.78, yMax = 0.95, speed = 0.12, accel = 0.40, idleMin = 0.1, idleMax = 0.8, dartChance = 0.06 },
  darter   = { yMin = 0.15, yMax = 0.90, speed = 0.16, accel = 0.70, idleMin = 0.0, idleMax = 0.4, dartChance = 0.20 },
  drifter  = { yMin = 0.30, yMax = 0.90, speed = 0.03, accel = 0.08, idleMin = 1.0, idleMax = 4.0, dartChance = 0.00 },
  lurker   = { yMin = 0.05, yMax = 0.60, speed = 0.05, accel = 0.20, idleMin = 2.0, idleMax = 6.0, dartChance = 0.10 },
}

local MARGIN_X, MAX_DT, ARRIVE = 0.06, 0.25, 0.02

local function rand(rng, a, b) return a + (b - a) * rng() end

function Motion.newSwimmer(rng, styleName, opts)
  local style = Motion.STYLES[styleName] or Motion.STYLES.midwater
  opts = opts or {}
  local s = {
    style = style, styleName = styleName,
    x = opts.x or rand(rng, MARGIN_X, 1 - MARGIN_X),
    y = opts.y or rand(rng, style.yMin, style.yMax),
    z = opts.z or rand(rng, 0.1, 0.9),
    vx = 0, vy = 0, facing = rng() < 0.5 and -1 or 1,
    speedScale = opts.speedScale or rand(rng, 0.85, 1.15),
    idle = 0, darting = 0,
  }
  Motion.pickTarget(s, rng)
  return s
end

function Motion.pickTarget(s, rng)
  local st = s.style
  s.tx = rand(rng, MARGIN_X, 1 - MARGIN_X)
  s.ty = rand(rng, st.yMin, st.yMax)
  s.tz = min(0.95, max(0.05, s.z + rand(rng, -0.2, 0.2)))
  if rng() < st.dartChance then s.darting = rand(rng, 0.4, 0.9) end
end

-- Force a destination (e.g. food) for this step; nil restores wandering.
function Motion.seek(s, x, y)
  s.seekX, s.seekY = x, y
end

function Motion.step(s, dt, rng)
  if dt <= 0 then return s end
  dt = min(dt, MAX_DT)
  local st = s.style
  local tx, ty = s.tx, s.ty
  local seeking = s.seekX ~= nil
  if seeking then tx, ty = s.seekX, s.seekY end

  if s.idle > 0 and not seeking then
    s.idle = s.idle - dt
    -- Idle: bleed off velocity and bob gently.
    s.vx, s.vy = s.vx * (1 - min(1, 2 * dt)), s.vy * (1 - min(1, 2 * dt))
  else
    local dx, dy = tx - s.x, ty - s.y
    local dist = sqrt(dx * dx + dy * dy)
    if dist < ARRIVE and not seeking then
      s.idle = rand(rng, st.idleMin, st.idleMax)
      Motion.pickTarget(s, rng)
    else
      local boost = (s.darting > 0 or seeking) and 2.2 or 1
      local maxSpeed = st.speed * s.speedScale * boost
      -- Slow down on approach so creatures settle instead of overshooting.
      local desired = min(maxSpeed, dist * 2.0)
      local dvx = (dx / max(dist, 1e-6)) * desired - s.vx
      local dvy = (dy / max(dist, 1e-6)) * desired * 0.6 - s.vy -- fish climb/dive slower than they swim
      local a = st.accel * boost * dt
      local dmag = sqrt(dvx * dvx + dvy * dvy)
      if dmag > a then dvx, dvy = dvx / dmag * a, dvy / dmag * a end
      s.vx, s.vy = s.vx + dvx, s.vy + dvy
    end
  end
  if s.darting > 0 then s.darting = max(0, s.darting - dt) end

  s.x = min(1 - MARGIN_X * 0.5, max(MARGIN_X * 0.5, s.x + s.vx * dt))
  s.y = min(0.98, max(0.02, s.y + s.vy * dt))
  s.z = s.z + (s.tz - s.z) * min(1, 0.3 * dt)
  -- Turn around only on a clear horizontal intent, so creatures don't flicker while idling.
  if abs(s.vx) > 0.004 then s.facing = s.vx < 0 and -1 or 1 end
  return s
end

-- Distance from a swimmer to a point, in tank units (for eating / collecting checks).
function Motion.distanceTo(s, x, y)
  local dx, dy = s.x - x, s.y - y
  return sqrt(dx * dx + dy * dy)
end

-- Deterministic LCG for tests and for seeding per-fish streams (not crypto, not WoW's random).
function Motion.newRng(seed)
  local state = (seed or 1) % 2147483647
  if state <= 0 then state = state + 2147483646 end
  return function()
    state = (state * 16807) % 2147483647
    return (state - 1) / 2147483646
  end
end
