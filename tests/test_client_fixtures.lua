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

T.describe("client capture 2026-12-06 (15 mob-loot sessions with build 08a1a0c, no fishing)", function()
  local db = loadCapture("capture-20261207-161832-1.lua")
  local c = db.capture
  local function reads()
    local out = {}
    for _, rec in ipairs(c.windows) do
      for _, e in ipairs(rec.ev) do
        if e.e == "LOOT_READY" or e.e == "LOOT_OPENED" then out[#out + 1] = e end
      end
    end
    return out
  end
  T.it("was written by Forever 1.60.1 build 71309 at account schema 3, with no addon Lua error", function()
    T.eq(db.schema, 3)
    T.eq(c.meta.build.build, "71309")
    T.eq(c.sessions, 15)
    T.eq(next(c.errors), nil, "capture.errors holds the addon's own Lua errors")
  end)
  T.it("names the loot source of every money slot: the creature that dropped it", function()
    local n = 0
    for _, e in ipairs(reads()) do
      for _, s in ipairs(e.slots or {}) do
        if s.slotType == 2 then
          n = n + 1
          T.eq(s.srcKind, "Creature")
          T.truthy((s.nSources or 0) >= 1, "a money slot lists at least one source")
        end
      end
    end
    T.truthy(n > 0, "the capture holds money slots")
  end)
  T.it("counted none of its 343 mob loot windows as a catch", function()
    T.eq(#c.windows, 343)
    for _, e in ipairs(reads()) do T.falsy(e.isFishing, "no read was fishing loot") end
    for _, rec in ipairs(c.windows) do
      for _, v in ipairs(rec.verdicts or {}) do T.falsy(v.confirmed, "no verdict confirmed a catch") end
    end
    T.eq(#c.catches, 0)
  end)
  T.it("shows the client firing LOOT_READY twice in one window, and one window with no LOOT_CLOSED", function()
    local twice, unclosed = 0, 0
    for _, rec in ipairs(c.windows) do
      local ready, closed = 0, 0
      for _, e in ipairs(rec.ev) do
        if e.e == "LOOT_READY" then ready = ready + 1 elseif e.e == "LOOT_CLOSED" then closed = closed + 1 end
      end
      if ready >= 2 then twice = twice + 1 end
      if closed == 0 then unclosed = unclosed + 1 end
    end
    T.truthy(twice > 0, "a window with a repeated LOOT_READY")
    T.truthy(unclosed > 0, "a window that never saw LOOT_CLOSED")
  end)
end)
