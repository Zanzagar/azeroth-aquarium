-- An independent oracle for companion/test/renderer/sim.test.js. Lua 5.1.
-- Runs the addon's own in-game tank (AzerothAquarium/Sim/Tank.lua) on native PUC Lua 5.1, sharing no code with the
-- page's driver: Core/Init, Core/Util, Sim/Motion and Sim/Tank load as the client loads them, each called with the
-- addon's name and the shared namespace; the residents are admitted as fish catches; the tank steps. Prints x, y, z
-- and facing for every swimmer, numbers to 17 significant digits.
--
-- Usage: lua tank-native.lua <AzerothAquarium folder> <seed> <steps> <fps> [<item> <quality>]...
-- Sim/Tank picks each swimmer's style from its quality (STYLE_BY_QUALITY), so the test gives the page the same styles.
local addon = assert(arg[1], "usage: lua tank-native.lua <addon> <seed> <steps> <fps> [<item> <quality>]...")
local seed, steps, fps = tonumber(arg[2]), tonumber(arg[3]), tonumber(arg[4])
assert(seed and steps and fps, "seed, steps and fps must be numbers")

local ns = {}
for _, name in ipairs({ "Core/Init.lua", "Core/Util.lua", "Sim/Motion.lua", "Sim/Tank.lua" }) do
  local chunk = assert(loadfile(addon .. "/" .. name))
  chunk("AzerothAquarium", ns)
end

local tank = ns.Tank.new(ns.Motion.newRng(seed), 1000)
local k = 5
while arg[k] ~= nil do
  local catch = { itemID = assert(tonumber(arg[k]), "item"), quality = assert(tonumber(arg[k + 1]), "quality") }
  assert(tank:Admit(catch, "fish", nil) == "swim", "the tank did not take a fish")
  k = k + 2
end

for _ = 1, steps do tank:Step(1 / fps) end
local out = {}
for i, s in ipairs(tank.swimmers) do
  out[i] = string.format("%.17g\t%.17g\t%.17g\t%.17g", s.x, s.y, s.z, s.facing)
end
io.write(table.concat(out, "\n"))
