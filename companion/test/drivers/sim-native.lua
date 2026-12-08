-- Native side of companion/test/renderer/sim.test.js. Lua 5.1.
-- Runs the page's own Lua driver (src/renderer/sim.js exports it as DRIVER_LUA; the test pipes it in on stdin) on
-- native PUC Lua 5.1, through the same calls the page makes: load the addon's files in order, reset with the seed,
-- add each resident, then step. Prints the driver's digest.
--
-- Usage: lua sim-native.lua <AzerothAquarium folder> <seed> <steps> <fps> <file count> <file>... [<item> <q> <style>]...
-- Each step is 1/fps seconds. Any error exits non-zero.
local driver = io.read("*a")
assert(loadstring(driver, "=driver"))()

local addon = assert(arg[1], "usage: lua sim-native.lua <addon> <seed> <steps> <fps> <file count> <file>... <resident>...")
local seed, steps, fps, files = tonumber(arg[2]), tonumber(arg[3]), tonumber(arg[4]), tonumber(arg[5])
assert(seed and steps and fps and files, "seed, steps, fps and file count must be numbers")

for i = 1, files do
  local name = arg[5 + i]
  local f = assert(io.open(addon .. "/" .. name, "rb"))
  local src = f:read("*a")
  f:close()
  aaqLoad(name, src)
end

aaqReset(seed)
local k = 6 + files
while arg[k] ~= nil do
  aaqAdd(assert(tonumber(arg[k]), "item"), assert(tonumber(arg[k + 1]), "q"), assert(arg[k + 2], "style"))
  k = k + 3
end

local dt = 1 / fps
for _ = 1, steps do aaqStep(dt) end
io.write(aaqDigest())
