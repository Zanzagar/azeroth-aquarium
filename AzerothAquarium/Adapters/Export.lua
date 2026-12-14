-- WoW glue: the tank as one line of text, written as the player logs out or reloads, for the desktop companion to read
-- (docs/design/asap-plan.md section 2.9; the format, AAQ 1, is its Appendix B, written by Core/Codec.lua). The line holds
-- what a viewer draws and nothing else: no capture data, character or realm names, chat or icons.
-- Evidence: stub-verified only (tests/test_export.lua). GDD probe P36 decodes the owner's own line on the PC.
local _, ns = ...

local Export = {}
ns.Export = Export
ns.RegisterModule("Export", Export)

-- A quality as a whole number from 0 to 5. One that cannot be read counts as 1: Core/Capture.lua stores a secret as the
-- string "<secret>", and Sim/Tank.lua copies a record's quality raw.
local function quality(v)
  local q = tonumber(v) or 1
  if q ~= q then q = 1 end -- NaN
  return math.max(0, math.min(5, math.floor(q)))
end

-- A swimmer as AAQ 1 writes it, or nil for one whose item is not a whole number above 0. From 2^53 on (infinity too) the
-- codec would refuse the number, and with it every export while that fish swims.
local function resident(s)
  local item = type(s) == "table" and s.itemID
  if type(item) ~= "number" or item <= 0 or item >= 2 ^ 53 or item ~= math.floor(item) then return nil end
  return { item = item, q = quality(s.quality), style = type(s.styleName) == "string" and s.styleName or "midwater" }
end

-- Writes the line and returns how many swimmers it left out. The line and its count are set last and together, so an
-- error on the way leaves the last save's pair as it was.
local function write()
  if not ns.tankFilled then error("the tank never filled (boot:tank), so there is no tank to write") end
  if not (ns.SelfTest and ns.SelfTest.exportOK) then error("AAQ 1 login checks did not pass") end
  local db, tank = ns.db, ns.tank
  if type(db.export) ~= "table" or db.export.seq == nil then error("the saved export count is missing") end
  if type(db.export.seq) ~= "number" then error("invalid saved export count") end
  -- A first export starts at one. Repeating one would be ignored by the companion.
  if db.export.seq == 0 and AzerothAquariumExport ~= nil then error("existing export has a zero count") end
  local seq = db.export.seq + 1
  if seq < 1 then error("the saved count is " .. tostring(db.export.seq) .. ", but it starts at 0") end
  local residents, leftOut = {}, 0
  for _, s in ipairs(tank.swimmers) do
    local r = resident(s)
    if r then residents[#residents + 1] = r else leftOut = leftOut + 1 end
  end
  local now = GetServerTime()
  local line = ns.Codec.exportLine({ v = 1, seq = seq, savedAt = now, clockOffset = now - time(), addon = ns.VERSION,
    tank = { capacity = tank.capacity }, residents = residents })
  AzerothAquariumExport = line
  db.export.seq = seq
  return leftOut
end

-- Into capture.errors, which keeps each distinct message once, with a count.
local function record(problem)
  if ns.Probe then ns.Probe.RecordError("export", problem) end
end

-- From PLAYER_LOGIN, when Main.lua fills the tank: a logout before that has nothing to write, and nothing failed.
function Export:OnLogin()
  local frame = CreateFrame("Frame")
  self.frame = frame
  frame:RegisterEvent("PLAYER_LOGOUT")
  frame:SetScript("OnEvent", function()
    if ns.readOnly then return end -- a newer addon's save: its line and its count stay as they are
    local ok, result = pcall(write)
    if not ok then
      record(result)
    elseif result > 0 then
      record(("swimmers left out: %d (the item is not a whole number above 0 and below 2^53)"):format(result))
    end
  end)
end
