local T = ...
local W = dofile("tests/stubs/wow_env.lua")
local env = W.new()
local ns = W.loadAddon(env)
local M = ns.Motion

T.describe("Motion", function()
  T.it("rng is deterministic and in [0,1)", function()
    local a, b = M.newRng(42), M.newRng(42)
    for _ = 1, 1000 do
      local x, y = a(), b()
      T.eq(x, y)
      T.truthy(x >= 0 and x < 1)
    end
  end)

  T.it("keeps every style inside the tank for a long simulation", function()
    for name in pairs(M.STYLES) do
      local rng = M.newRng(7)
      local s = M.newSwimmer(rng, name)
      for _ = 1, 20000 do
        M.step(s, 1 / 30, rng)
        T.truthy(s.x >= 0 and s.x <= 1 and s.y >= 0 and s.y <= 1, name .. " left the tank")
        T.truthy(s.x == s.x and s.y == s.y, name .. " produced NaN")
      end
    end
  end)

  T.it("bottom dwellers spend most of their time near the floor", function()
    local rng = M.newRng(3)
    local s = M.newSwimmer(rng, "bottom")
    local low, n = 0, 0
    for _ = 1, 30000 do
      M.step(s, 1 / 30, rng)
      n = n + 1
      if s.y < 0.3 then low = low + 1 end
    end
    T.truthy(low / n > 0.9, "bottom fraction " .. low / n)
  end)

  T.it("actually moves and turns around over time", function()
    local rng = M.newRng(11)
    local s = M.newSwimmer(rng, "midwater")
    local minX, maxX, flips, last = 1, 0, 0, s.facing
    for _ = 1, 30 * 120 do
      M.step(s, 1 / 30, rng)
      minX, maxX = math.min(minX, s.x), math.max(maxX, s.x)
      if s.facing ~= last then flips = flips + 1; last = s.facing end
    end
    T.truthy(maxX - minX > 0.4, "range " .. (maxX - minX))
    T.truthy(flips >= 2, "flips " .. flips)
  end)

  T.it("seek pulls a swimmer to food quickly", function()
    local rng = M.newRng(5)
    local s = M.newSwimmer(rng, "drifter", { x = 0.1, y = 0.5 })
    M.seek(s, 0.9, 0.5)
    local t = 0
    while M.distanceTo(s, 0.9, 0.5) > 0.03 and t < 60 do M.step(s, 1 / 30, rng); t = t + 1 / 30 end
    T.truthy(t < 30, "took " .. t .. "s")
  end)

  T.it("clamps huge frame times so a hitch cannot teleport a fish", function()
    local rng = M.newRng(9)
    local s = M.newSwimmer(rng, "darter", { x = 0.5, y = 0.5 })
    local x0, y0 = s.x, s.y
    M.step(s, 30, rng)
    T.truthy(math.abs(s.x - x0) < 0.2 and math.abs(s.y - y0) < 0.2)
  end)
end)
