-- The aquarium: the residents, the Reserve and Brookwater's frames. Pure. aq is the saved table, and nothing is kept here.
-- Shape: docs/design/living-barrel.md sections 1 and 11, `aquarium`. Implements docs/design/owner-forks.md#decided-tank-scope-2026-12-01
-- (one account-wide aquarium) and #decided-fish-care-2026-12-01: what the player owns leaves only by his own act. So a
-- full place refuses a fish and never makes room for it (docs/design/gdd.md:313). The caller answers for ns.readOnly.
-- A fish can be saved in a place Living Barrel does not have, by a later rung. That place has no room here, and the fish
-- in it is not found: it stays as it is.
local _, ns = ...

local Aquarium = {}
ns.Aquarium = Aquarium

-- Brookwater's row of the chambers (K26, docs/design/gdd.md:205): its frames, and what each holds, costs and asks.
local function brookwater() return ns.K.K26.chambers[1] end

function Aquarium.new()
  return { nextId = 1, chambers = { brook = { level = 1, floor = 0, part = 0 } }, residents = {},
    reserve = { slots = ns.K.K24.free }, released = {}, damaged = {} }
end

-- The frame Brookwater has now: its name and its level.
function Aquarium.frame(aq)
  local level = aq.chambers.brook.level
  return brookwater().frames[level], level
end

-- How many fish it shows.
function Aquarium.capacity(aq) return brookwater().capacity[aq.chambers.brook.level] end

-- The ids of the residents in one of the two places, "brook" or "reserve", ascending.
function Aquarium.ids(aq, where)
  local ids = {}
  for id, r in pairs(aq.residents) do
    if r.at == where then ids[#ids + 1] = id end
  end
  table.sort(ids)
  return ids
end

-- The open places of one place. More fish than it holds, in a save changed by hand, are allowed to stand.
function Aquarium.free(aq, where)
  local places = where == "brook" and Aquarium.capacity(aq) or where == "reserve" and aq.reserve.slots or 0
  return math.max(0, places - #Aquarium.ids(aq, where))
end

-- A number a save may hold (living-barrel.md section 1).
local function sound(v) return type(v) == "number" and v >= 0 and v < 2 ^ 53 and v == math.floor(v) end

-- An id leaves room for a sound nextId above it.
local function isId(v) return sound(v) and v >= 1 and v + 1 < 2 ^ 53 end

-- Every id there is, as a set: those of fish that are no residents included.
local function known(aq)
  local all = {}
  local function see(id)
    if isId(id) then all[id] = true end
  end
  for id in pairs(aq.residents) do see(id) end
  for _, name in ipairs({ "released", "damaged" }) do
    for _, row in pairs(aq[name]) do
      if type(row) == "table" then see(row.id) end
    end
  end
  return all
end

-- The id for one more fish: nextId. Where that is no id, or one that something has, it is the lowest that nothing has, so
-- a new fish never takes the place of an old one. Only a save changed by hand gets there: Aquarium.repair puts a stale
-- nextId right, and play cannot reach the last number.
local function takeId(aq)
  local all, id = known(aq), aq.nextId
  if isId(id) and not all[id] then
    aq.nextId = id + 1
    return id
  end
  id = 1
  while all[id] do id = id + 1 end
  return id
end

-- Copies the record in and returns its id, or nil and "full".
function Aquarium.add(aq, resident, where)
  if Aquarium.free(aq, where) == 0 then return nil, "full" end
  local id, r = takeId(aq), ns.Util.deepCopy(resident)
  r.at = where
  aq.residents[id] = r
  return id
end

local function isPlace(at) return at == "brook" or at == "reserve" end

-- A resident in one of Living Barrel's two places, or nil.
local function here(aq, id)
  local r = aq.residents[id]
  return r and isPlace(r.at) and r or nil
end

-- Returns true, or nil and "gone", "there" (it already lives there) or "full".
function Aquarium.move(aq, id, where)
  local r = here(aq, id)
  if not r then return nil, "gone" end
  if r.at == where then return nil, "there" end
  if Aquarium.free(aq, where) == 0 then return nil, "full" end
  r.at = where
  return true
end

-- A Reserve fish and a display fish trade places in one step, so it needs no room. Returns true, or nil and "gone" or
-- "there" (the first is on display already, or the second is in the Reserve already).
function Aquarium.swap(aq, inID, outID)
  local into, out = here(aq, inID), here(aq, outID)
  if not into or not out then return nil, "gone" end
  if into.at == "brook" or out.at == "reserve" then return nil, "there" end
  into.at, out.at = "brook", "reserve"
  return true
end

local function byId(a, b) return a.id < b.id end

-- Lets a fish go (docs/design/owner-forks.md#decided-keep-rule-2026-12-01): the player's own act, and the only one that takes
-- a fish from him. The window asks him first. The record waits in `released`, whole. now: the server time, here and below.
-- Returns true, or nil and "gone".
function Aquarium.release(aq, id, now)
  local r = here(aq, id)
  if not r then return nil, "gone" end
  aq.residents[id] = nil
  aq.released[#aq.released + 1] = { id = id, r = r, at = now }
  table.sort(aq.released, byId)
  return true
end

-- Its 24 hours (K60) are over. A server time of 0 is one that nobody knew, so it ends nothing.
local function isLate(row, now) return row.at > 0 and now - row.at >= ns.K.K60.undoHours * 3600 end

-- Brings a released fish back under its own id: to the place it left while that has room, else to the other. Returns true,
-- or nil and "gone", "late" or "full". A refused one keeps its row.
function Aquarium.undo(aq, id, now)
  for i, row in ipairs(aq.released) do
    if row.id == id and isPlace(row.r.at) then
      if isLate(row, now) then return nil, "late" end
      local at = row.r.at
      if Aquarium.free(aq, at) == 0 then at = at == "brook" and "reserve" or "brook" end
      if Aquarium.free(aq, at) == 0 then return nil, "full" end
      table.remove(aq.released, i)
      row.r.at, aq.residents[id] = at, row.r
      return true
    end
  end
  return nil, "gone"
end

-- Lets go for good of every fish whose 24 hours are over. Returns a row of logs.pedigree for each, about 30 bytes:
-- "item;grade;w;q;n;releasedAt". A server time that jumps backwards makes no fish late, so it lets none go.
-- TUNABLE, no document says it: a fish released at an unknown time (0) has its 24 hours from the first known one, because
-- counted from 0 they would be over at once.
function Aquarium.expire(aq, now)
  local kept, stubs = {}, {}
  for _, row in ipairs(aq.released) do
    if row.at == 0 then row.at = now end
    if isLate(row, now) and isPlace(row.r.at) then
      local r = row.r
      stubs[#stubs + 1] = ("%.0f;%.0f;%.0f;%.0f;%.0f;%.0f"):format(r.item, r.grade, r.w, r.q, r.origin.n, row.at)
    else
      kept[#kept + 1] = row
    end
  end
  aq.released = kept
  return stubs
end

-- The frame on offer after the present one, or nil at the last. can: it can be bought now. why, when not: "keeper" before
-- "glimmer".
function Aquarium.nextFrame(aq, wallet, keeperLevel)
  local row, level = brookwater(), aq.chambers.brook.level + 1
  local name, cost, keeper = row.frames[level], row.cost[level], row.keeper[level]
  if not name then return nil end
  local why = keeperLevel < keeper and "keeper" or wallet.glimmer < cost and "glimmer" or nil
  return { level = level, name = name, cost = cost, keeper = keeper, capacity = row.capacity[level], can = not why, why = why }
end

-- K24, first evening 2E. Only sell a whole tier from a known capacity. Leave unusual or later saves alone.
function Aquarium.nextReserve(aq, wallet, keeperLevel)
  local k, slots = ns.K.K24, aq.reserve.slots
  if slots < k.free or slots + k.step > k.max then return nil end
  local cost = k.costs[1 + (slots - k.free) / k.step]
  if not cost then return nil end
  local why = keeperLevel < k.keeper and "keeper" or wallet.glimmer < cost and "glimmer" or nil
  return { slots = slots + k.step, step = k.step, cost = cost, keeper = k.keeper, can = not why, why = why }
end

-- The player may only buy the capacity shown when the offer was made.
function Aquarium.buyReserve(aq, wallet, keeperLevel, slots)
  local offer = Aquarium.nextReserve(aq, wallet, keeperLevel)
  if not offer then return nil, "max" end
  if offer.slots ~= slots then return nil, "changed" end
  if not offer.can then return nil, offer.why end
  wallet.glimmer = wallet.glimmer - offer.cost
  aq.reserve.slots = slots
  return true
end

-- Pays for the next frame. Returns true, or nil and "max", "keeper" or "glimmer".
function Aquarium.buy(aq, wallet, keeperLevel)
  local frame = Aquarium.nextFrame(aq, wallet, keeperLevel)
  if not frame then return nil, "max" end
  if not frame.can then return nil, frame.why end
  wallet.glimmer = wallet.glimmer - frame.cost
  aq.chambers.brook.level = frame.level
  return true
end

-- TUNABLE: no document gives a number for this one.
Aquarium.DEFAULTS = {
  nameBytes = 24, -- long enough for two words, short enough for one line of a card (living-barrel.md section 6)
  provisional = true,
}

-- Every whole UTF-8 character above ASCII: no overlong form, no surrogate, nothing past U+10FFFF.
local UTF8 = { "[\194-\223][\128-\191]", "\224[\160-\191][\128-\191]", "[\225-\236\238\239][\128-\191][\128-\191]",
  "\237[\128-\159][\128-\191]", "\240[\144-\191][\128-\191][\128-\191]", "[\241-\243][\128-\191][\128-\191][\128-\191]",
  "\244[\128-\143][\128-\191][\128-\191]" }

local function isUTF8(text)
  for _, character in ipairs(UTF8) do text = text:gsub(character, " ") end -- a blank, so that what is left never joins up
  return not text:find("[\128-\255]")
end

-- A name a fish may have (living-barrel.md section 6). "|" begins the client's own codes, such as a colour.
local function isName(v)
  if type(v) ~= "string" or v == "" or #v > Aquarium.DEFAULTS.nameBytes then return false end
  return not v:find("[%z\1-\31\127|]") and not v:find("\194[\128-\159]") and isUTF8(v)
end

-- What the player typed, without control characters, "|" and the spaces around it, or nil when nothing is left. A space
-- here is " " alone: "%s" may take a byte out of a letter.
local function tidy(text)
  text = text:gsub("[%z\1-\31\127|]", ""):gsub("\194[\128-\159]", ""):gsub("^ +", "")
  return text:match("^.*[^ ]") -- in one step, where "(.-) *$" tries every space inside a long text
end

-- Gives a fish its name (K57), or takes it away for an empty text. A name that is too long is refused, never cut. Returns
-- true, or nil and "keeper" (the level is too low), "gone" or "bad".
function Aquarium.rename(aq, id, text, keeperLevel)
  if keeperLevel < ns.K.K57.namingAt then return nil, "keeper" end
  local r = here(aq, id)
  if not r then return nil, "gone" end
  if text == "" then
    r.name = nil
    return true
  end
  local name = type(text) == "string" and isUTF8(text) and tidy(text) -- tidy() could join two halves into a letter
  if not isName(name) then return nil, "bad" end
  r.name = name
  return true
end

local function isOrigin(o)
  return type(o) == "table" and sound(o.map) and sound(o.ts) and sound(o.n) and sound(o.who)
    and (o.slot == nil or sound(o.slot) and o.slot > 0)
end

-- Mends all of a fish but its place and what makes it a fish (living-barrel.md section 7).
local function mendFish(r, path, mend)
  local function keep(ok, field, value)
    if not ok then mend(r, field, value, path .. "." .. field) end
  end
  keep(isOrigin(r.origin), "origin", { map = 0, ts = 0, n = 0, who = 0 })
  for _, field in ipairs({ "careSec", "fedUntil", "makeUntil", "acc" }) do keep(sound(r[field]), field, 0) end
  -- The lost Bloated flag decides which item was caught. Without `who` nobody rolls this fish again.
  if not sound(r.flags) then r.origin.who = 0 end
  keep(sound(r.flags), "flags", 0)
  keep(r.name == nil or isName(r.name), "name", nil)
  keep(r.iq == nil or sound(r.iq) and r.iq <= 7, "iq", nil) -- Env.itemQuality's range
end

-- The keys of a saved table, numbers before texts, so that a reload finds them in the same order. pairs() has none.
local function sortedKeys(t)
  local keys = {}
  for key in pairs(t) do keys[#keys + 1] = key end
  table.sort(keys, function(a, b)
    local kind, other = type(a), type(b)
    if kind ~= other then return kind < other end
    if kind == "number" or kind == "string" then return a < b end
    return tostring(a) < tostring(b)
  end)
  return keys
end

local TABLES = { "chambers", "residents", "reserve", "released", "damaged" }

-- Mends an aquarium out of a save where it stands. check is ns.Resident.check. Returns a list of notes, empty when nothing
-- was wrong. A record that check refuses goes to `damaged`, whole, and so does a released fish whose hour is lost. No fish
-- is let go, nothing here grants anything, and what a later rung saved stays as it is.
function Aquarium.repair(aq, check)
  local notes, new = {}, Aquarium.new()
  local function note(...) notes[#notes + 1] = table.concat({ ... }) end
  -- Gives t[field] a sound value. path names the field in the note, which never repeats what was found there.
  local function mend(t, field, value, path)
    t[field] = value
    if type(value) == "number" then value = ("%.0f"):format(value) end
    note(path, " was damaged: ", value == nil and "dropped" or "now " .. (type(value) == "table" and "a new one" or value))
  end

  for _, name in ipairs(TABLES) do
    if type(aq[name]) ~= "table" then mend(aq, name, new[name], "aquarium." .. name) end
  end
  if type(aq.chambers.brook) ~= "table" then
    mend(aq.chambers, "brook", new.chambers.brook, "aquarium.chambers.brook")
  end

  local function mendRange(t, field, low, high, path)
    local v = t[field]
    if not (sound(v) and v >= low and v <= high) then mend(t, field, low, path .. "." .. field) end
  end
  local K24 = ns.K.K24
  mendRange(aq.chambers.brook, "level", 1, #brookwater().frames, "aquarium.chambers.brook")
  mendRange(aq.chambers.brook, "floor", 0, 2 ^ 53, "aquarium.chambers.brook")
  mendRange(aq.chambers.brook, "part", 0, 19, "aquarium.chambers.brook")
  mendRange(aq.reserve, "slots", K24.free, K24.maxWithTalent, "aquarium.reserve")

  -- No id is ever given twice, so nextId goes above each one there is.
  local highest = 0
  for id in pairs(known(aq)) do highest = math.max(highest, id) end
  if not (sound(aq.nextId) and aq.nextId > highest) then
    mend(aq, "nextId", highest + 1, "aquarium.nextId")
  end

  -- A list with holes has no certain end, and what is set aside below goes behind it.
  local damaged = {}
  for i, key in ipairs(sortedKeys(aq.damaged)) do damaged[i] = aq.damaged[key] end
  aq.damaged = damaged

  local function pathOf(id, where) return "aquarium." .. (where or "residents") .. "." .. ("%.0f"):format(id) end
  -- Mends a fish, unless a later rung put it in a place of its own.
  local function mendRecord(r, path)
    if type(r.at) ~= "string" or r.at == "" then mend(r, "at", "reserve", path .. ".at") end
    if isPlace(r.at) then mendFish(r, path, mend) end
  end
  local function setAside(r, id, path, why)
    aq.damaged[#aq.damaged + 1] = { id = id, r = r, why = why }
    note(path, " was set aside: ", why)
  end
  -- True for a fish, which is mended. Anything else is set aside.
  local function settle(r, id, path)
    local ok, why = check(r)
    if ok then mendRecord(r, path) else setAside(r, id, path, why) end
    return ok
  end
  -- A sound fish under a damaged id gets a new one. All are taken out first: a damaged id can be the next one given.
  local lifted = {}
  for _, id in ipairs(sortedKeys(aq.residents)) do
    local r = aq.residents[id]
    if not isId(id) then
      lifted[#lifted + 1], aq.residents[id] = r, nil
    elseif not settle(r, id, pathOf(id)) then
      aq.residents[id] = nil
    end
  end
  for _, r in ipairs(lifted) do
    local id = check(r) and takeId(aq) or nil
    if id then
      aq.residents[id] = r
      note(pathOf(id), " is a new id: the old one was damaged")
    end
    settle(r, id, id and pathOf(id) or "a resident with a damaged id")
  end

  -- A released fish is mended as well: it can still come back, and it leaves a row when it does not. Its id must be its own.
  local rows, taken = {}, {}
  for _, key in ipairs(sortedKeys(aq.released)) do
    local row = aq.released[key]
    local isRow = type(row) == "table"
    local id = isRow and isId(row.id) and row.id or nil
    local ok, why = check(isRow and row.r)
    if ok and not sound(row.at) then ok, why = nil, "bad time" end
    if ok then
      if not id or aq.residents[id] or taken[id] then
        id = takeId(aq)
        row.id = id
        note(pathOf(id, "released"), " is a new id: the old one was damaged or another fish's")
      end
      taken[id], rows[#rows + 1] = true, row
      mendRecord(row.r, pathOf(id, "released"))
    else
      local found = row
      if isRow and row.r ~= nil then found = row.r end
      setAside(found, id, id and pathOf(id, "released") or "a released row without an id", "released, " .. why)
    end
  end
  table.sort(rows, byId)
  aq.released = rows

  -- An id is one fish's alone. One that still swims or can come back keeps it before one that was set aside.
  for _, row in ipairs(aq.damaged) do
    local id
    if type(row) == "table" then id = row.id end
    if id ~= nil and not isId(id) then
      mend(row, "id", nil, "aquarium.damaged.id")
    elseif id and (aq.residents[id] or taken[id]) then
      row.id = nil
      note(pathOf(id, "damaged"), " lost its id: another fish has it")
    elseif id then
      taken[id] = true
    end
  end
  return notes
end
