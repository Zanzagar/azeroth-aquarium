-- Cross-codec driver for companion/test/cross-codec.test.js. Lua 5.1. Usage: lua aaq1-encode.lua <repo root>
-- Encodes asap-plan.md Appendix B's golden payloads with the addon's own AzerothAquarium/Core/Codec.lua (W1) and
-- prints one "<name><TAB><frame>" line per vector. The payloads are Appendix B's Lua tables, copied as written.
-- The addon's Core files load as the client loads them: in TOC order up to Core\Codec.lua, each called with the addon
-- name and the shared namespace table as its varargs. A codec the TOC does not list is an error, because the client
-- would never load it. Any error exits non-zero, so the test fails rather than skips.
local root = assert(arg[1], "usage: lua aaq1-encode.lua <repo root>")
local addon = root .. "/AzerothAquarium/"
local ns = {}

local function load(rel)
  local chunk = assert(loadfile(addon .. rel))
  chunk("AzerothAquarium", ns)
end

local toc = assert(io.open(addon .. "AzerothAquarium.toc", "rb"))
local codecListed = false
for line in toc:lines() do
  local file = line:match("^(Core\\[%w_]+%.lua)%s*$")
  if file then
    load((file:gsub("\\", "/")))
    if file == "Core\\Codec.lua" then
      codecListed = true
      break
    end
  end
end
toc:close()
assert(codecListed, "the TOC does not list Core\\Codec.lua, so the client would never load it")

local Codec = ns.Codec
assert(type(Codec) == "table", "Core/Codec.lua did not set ns.Codec")
assert(type(Codec.exportLine) == "function", "ns.Codec.exportLine is not a function")

local VECTORS = {
  { name = "G1", payload = { v = 1, seq = 1, savedAt = 1795000000, clockOffset = 0, addon = "dev",
    tank = { capacity = 12 }, residents = {} } },
  { name = "G2", payload = { v = 1, seq = 7, savedAt = 1795000123, clockOffset = -3, addon = "v0.1.0-beta1",
    tank = { capacity = 12 },
    residents = { { item = 6291, q = 1, style = "midwater" }, { item = 6358, q = 2, style = "darter" } } } },
  { name = "G3", payload = { v = 1, seq = 4294967296, savedAt = 2147483648, clockOffset = -2147483649,
    addon = "q\"\\\n\t\1/\195\169", tank = { capacity = 12, _x = true, Zed = false }, residents = {} } },
}

for _, vector in ipairs(VECTORS) do
  local frame = Codec.exportLine(vector.payload)
  assert(type(frame) == "string", vector.name .. ": exportLine returned a " .. type(frame))
  io.write(vector.name, "\t", frame, "\n")
end
