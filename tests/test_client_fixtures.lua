-- Regression tests built on CLIENT-VERIFIED captures (fixtures/captures/). These pin the client's
-- real data shapes, which the stubs only model.
local T = ...
local W = dofile("tests/stubs/wow_env.lua")

local function loadCapture(name)
  local chunk = assert(loadfile("fixtures/captures/" .. name))
  local data = {}
  setfenv(chunk, data)
  chunk()
  return data.AzerothAquariumDB
end

T.describe("client capture 2026-12-01 (crafting session)", function()
  local db = loadCapture("capture-20261201-043743-1.lua")
  local env = W.new()
  local ns = W.loadAddon(env)
  T.it("was written by Forever 1.60.1 build 71139 with every probed API present", function()
    T.eq(db.capture.meta.build.build, "71139")
    T.eq(db.capture.meta.build.toc, 16001)
    for name, kind in pairs(db.capture.apiPresence) do T.eq(kind, "function", name) end
  end)
  T.it("parses the itemID from every real own-loot line (new |cnIQ quality tag)", function()
    local n = 0
    for _, e in ipairs(db.capture.events) do
      if e.e == "CHAT_MSG_LOOT" and e.text then
        n = n + 1
        T.truthy(e.text:find("|cnIQ", 1, true), "client link uses the |cnIQ tag")
        T.eq(ns.Env.itemIDFromLink(e.text), e.itemID)
      end
    end
    T.truthy(n > 0)
  end)
  T.it("records plain (non-secret) spellIDs for the player's own casts", function()
    for _, e in ipairs(db.capture.events) do
      if e.e == "UNIT_SPELLCAST_SENT" then T.eq(type(e.spellID), "number") end
    end
  end)
end)
