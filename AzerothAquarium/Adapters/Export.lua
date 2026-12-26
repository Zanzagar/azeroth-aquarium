-- WoW glue: the saved aquarium as one line of text, written as the player logs out or reloads, for the desktop companion to
-- read (docs/design/owner-forks.md#decided-asap-companion-2026-12-07; docs/design/asap-plan.md section 2.9; the format, AAQ 1,
-- is its Appendix B, written by Core/Codec.lua). The line holds what a viewer shows of the fish on display and nothing else:
-- no Reserve, no Glimmer or XP, no capture data, character or realm names, chat or icons.
-- Evidence: stub-verified only (tests/test_export.lua). GDD probe P36 decodes the owner's own line on the PC.
local _, ns = ...
local Env = ns.Env

local Export = {}
ns.Export = Export
ns.RegisterModule("Export", Export)

-- TUNABLE: no document gives a longest text.
Export.TUNABLE = {
  provisional = true,
  textBytes = 48, -- twice the longest name a player can give (Sim/Aquarium.lua), and more than any in Data/Catalog.lua
}

-- A quality as a whole number from 0 to 5. One that cannot be read counts as 1.
local function quality(v)
  local q = tonumber(v) or 1
  if q ~= q then q = 1 end -- NaN
  return math.max(0, math.min(5, math.floor(q)))
end

-- v if it is a whole number from 1 to `most`, else nil. The codec refuses any other number, and with it every export while
-- that fish is there.
local MAX = 2 ^ 53 - 1
local function whole(v, most)
  return type(v) == "number" and v >= 1 and v <= most and v == math.floor(v) and v or nil
end

-- One letter of UTF-8: every form that RFC 3629 section 4 allows.
local LETTER = { "^[%z\1-\127]", "^[\194-\223][\128-\191]", "^\224[\160-\191][\128-\191]", "^[\225-\236\238\239][\128-\191][\128-\191]",
  "^\237[\128-\159][\128-\191]", "^\240[\144-\191][\128-\191][\128-\191]", "^[\241-\243][\128-\191][\128-\191][\128-\191]",
  "^\244[\128-\143][\128-\191][\128-\191]" }
local function letterEnd(text, at)
  for _, form in ipairs(LETTER) do
    local _, last = text:find(form, at)
    if last then return last end
  end
end

-- The text's whole letters, as many as fit, up to the first byte that is part of none: the companion refuses a line whole
-- when one byte of it is no UTF-8.
local function letters(text)
  local kept = 0
  while true do
    local last = letterEnd(text, kept + 1)
    if not last or last > Export.TUNABLE.textBytes then return text:sub(1, kept) end
    kept = last
  end
end

-- A row of the view (docs/design/living-barrel.md section 3) as AAQ 1 writes it, or nil for one whose item is not a whole
-- number above 0. q is the quality of the item, because the companion picks a fish's body and colours by it: the catalogue's,
-- or for an item that it lacks the one the fish was caught with, which only the save has. The rolled quality is `tier`.
-- weight: hundredths of a pound. Of the tier, the grade and the weight, one that cannot be read is left out, and the fish stays.
local function resident(row)
  local item = type(row) == "table" and whole(row.item, MAX)
  if not item then return nil end
  local known, saved = ns.Catalog.byID[item], ns.game.db.aquarium.residents[row.id]
  return { item = item, q = quality(known and known.quality or saved and saved.iq),
    style = letters(type(row.style) == "string" and row.style or "midwater"), tier = whole(row.q, 5), grade = whole(row.grade, 7),
    weight = whole(row.w, MAX), name = letters(type(row.name) == "string" and row.name or Env.itemName(item)) }
end

-- Writes the line and returns how many fish it left out. The line and its count are set last and together, so an error on
-- the way leaves the last save's pair as it was.
local function write()
  if not ns.tankFilled then error("the login did not finish the tank (boot:tank or living:draw)") end
  if not (ns.SelfTest and ns.SelfTest.exportOK) then error("AAQ 1 login checks did not pass") end
  local db = ns.db
  if type(db.export) ~= "table" or db.export.seq == nil then error("the saved export count is missing") end
  if type(db.export.seq) ~= "number" then error("invalid saved export count") end
  -- A first export starts at one. Repeating one would be ignored by the companion.
  if db.export.seq == 0 and AzerothAquariumExport ~= nil then error("existing export has a zero count") end
  local seq = db.export.seq + 1
  if seq < 1 then error("the saved count is " .. tostring(db.export.seq) .. ", but it starts at 0") end
  local view, residents, leftOut = ns.game:View(), {}, 0
  for _, row in ipairs(view.display) do
    local r = resident(row)
    if r then residents[#residents + 1] = r else leftOut = leftOut + 1 end
  end
  local now = GetServerTime()
  local line = ns.Codec.exportLine({ v = 1, seq = seq, savedAt = now, clockOffset = now - time(), addon = ns.VERSION,
    tank = { capacity = view.chamber.capacity }, residents = residents })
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
      record(("fish left out: %d (the item is not a whole number above 0 and below 2^53)"):format(result))
    end
  end)
end
