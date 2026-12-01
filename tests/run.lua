-- Test runner: lua tests/run.lua tests/test_*.lua   (run from the repo root)
package.path = "./tests/?.lua;./tests/stubs/?.lua;" .. package.path
local T = dofile("tests/testlib.lua")
local files = { ... }
table.sort(files)
for _, f in ipairs(files) do T.loadFile(f) end
local ok = T.report()
os.exit(ok and 0 or 1)
