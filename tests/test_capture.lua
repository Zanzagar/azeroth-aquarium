local T = ...
local W = dofile("tests/stubs/wow_env.lua")
local env = W.new()
local ns = W.loadAddon(env)
local Capture = ns.Capture

T.describe("Capture.Sanitize", function()
  local secretMarker = {}
  local c = Capture.new({}, { isSecret = function(v) return v == secretMarker end })
  T.it("keeps primitives and replaces unsafe values", function()
    T.eq(c:Sanitize(5), 5)
    T.eq(c:Sanitize("s"), "s")
    T.eq(c:Sanitize(true), true)
    T.eq(c:Sanitize(0 / 0), "<nan>")
    T.eq(c:Sanitize(print), "<function>")
    T.eq(c:Sanitize(secretMarker), "<secret>")
  end)
  T.it("limits depth and string length", function()
    local deep = { a = { b = { c = { d = 1 } } } }
    T.deepEq(c:Sanitize(deep), { a = { b = { c = "<table>" } } })
    T.eq(#c:Sanitize(string.rep("x", 1000)), 303)
  end)
  T.it("Pack preserves nil positions through n", function()
    local p = c:Pack(1, nil, 3)
    T.eq(p.n, 3); T.eq(p[1], 1); T.eq(p[2], nil); T.eq(p[3], 3)
  end)
end)

T.describe("Capture storage", function()
  T.it("caps events and catches and honours enabled=false", function()
    local store = { enabled = true }
    local c = Capture.new(store, { maxEvents = 3, maxCatches = 2, now = function() return 1.23456 end })
    for i = 1, 5 do c:Event("E" .. i) end
    T.eq(#store.events, 3)
    T.eq(store.events[1].e, "E3")
    T.eq(store.events[3].t, 1.235)
    for i = 1, 3 do c:Catch({ i = i }) end
    T.eq(#store.catches, 2)
    store.enabled = false
    c:Event("ignored")
    T.eq(store.events[3].e, "E5")
  end)
end)
