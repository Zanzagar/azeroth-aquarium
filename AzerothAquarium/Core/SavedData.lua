-- Pure SavedVariables schema handling: defaults, versioned migrations, future-schema safety.
-- Every schema bump adds migrations[N] (N = the version it migrates TO) and a test.
local _, ns = ...
local Util = ns.Util

local SavedData = {}
ns.SavedData = SavedData

SavedData.ACCOUNT_SCHEMA = 6
SavedData.CHAR_SCHEMA = 3

function SavedData.AccountDefaults()
  local defaults = {
    schema = SavedData.ACCOUNT_SCHEMA,
    -- Account-wide settings (account schema 4). One value for every character
    -- (docs/design/owner-forks.md#decided-round3-defaults-2026-12-07).
    settings = {
      afk = "pause",    -- "When AFK": "pause" (the default) or "watch" (Keep watch); idle-progression.md K301
      sound = true,     -- "Sounds": every sound of ours behind one mute (docs/design/ui-style.md Rule 5)
      -- Account schema 5 (docs/design/living-barrel.md section 1).
      verbosity = 1,    -- 0: no line in the chat when a fish turns hungry
      popups = true,    -- the toasts and banners
      keep = { mode = "rule" }, -- what becomes of a catch: "rule" (Sim/KeepRule.lua) or "all"
      places = {},      -- where the player left each window: IsPlace, below
      line = true,      -- the fishing row (account schema 6)
    },
    export = { seq = 0 }, -- the AAQ 1 export line's sequence number (docs/design/asap-plan.md section 2.9)
    capture = {
      enabled = true,   -- client-evidence capture (see Capture/Probe.lua); /aquarium capture off
      meta = {},
      apiPresence = {},
      events = {},      -- capped ring of recent raw event records
      catches = {},     -- capped list of structured fishing-catch records
      windows = {},     -- capped per-loot-window traces (Capture/Probe.lua, account schema 2)
      errors = {},      -- our own Lua errors, deduplicated (Capture/Probe.lua, account schema 2)
      afk = {},         -- AFK evidence, P33-P35: flag reads, away changes, logouts, the Watch view's opens and closes
                        -- (Adapters/Away.lua, UI/TankWindow.lua; account schema 4)
      sessions = 0,
    },
  }
  -- The living tank (account schema 5). Core loads before Sim, so ns.Game is looked up here, not at file level.
  for name, value in pairs(ns.Game.newState()) do defaults[name] = value end
  return defaults
end

function SavedData.CharDefaults()
  return { schema = SavedData.CHAR_SCHEMA, credit = { feats = {} } }
end

-- migrations[N](db, report) upgrades a db at version N-1 to version N, in place. report: what Load returns.
SavedData.accountMigrations = {}
SavedData.charMigrations = {}

-- Character schema 2 (2026-12-01): ui.renderMode ("2d" | "scene" | "models") and ui.modelCap (a whole
-- number >= 0), the tank's look and model cap, which UI/TankWindow.lua reads with validation and
-- defaults. Schema-1 data holds neither key, so there is nothing to convert; the bump makes a
-- schema-1 build open such data read-only instead of rewriting it.
SavedData.charMigrations[2] = function() end

-- Character schema 3. A missing mark means the next real rank is a baseline, never a windfall.
SavedData.charMigrations[3] = function(db) db.credit = { feats = {} } end

-- Account schema 2 (2026-12-01): capture.windows (per-loot-window traces) and capture.errors (our own
-- Lua errors), both added by the hardened probe. Purely additive: the defaults merge creates them; the
-- migration makes sure a damaged value is a table. A schema-1 build now opens this data read-only.
-- (The GDD's own "schema 2" for R1's persistent tank therefore moved up; after account schemas 3 and 4
-- below, it is account schema 5.)
SavedData.accountMigrations[2] = function(db)
  db.capture = type(db.capture) == "table" and db.capture or {}
  if type(db.capture.windows) ~= "table" then db.capture.windows = {} end
  if type(db.capture.errors) ~= "table" then db.capture.errors = {} end
end

-- Account schema 3 (2026-12-01): new fields inside the capture's records, added when the probe began
-- filing each Catch verdict under the record whose read listed its unit. A verdict may carry
-- catchWindow (Catch's number for its window), catchAt (the GetTime of the read that opened that
-- window) and catchUnitAt (the GetTime of the read that listed the unit). One filed in its record, in
-- capture.windows, also has the new how = "window"; one that no record holds goes into the general
-- ring (capture.events) with how = "none". A slot that merges several loot sources may carry srcIds
-- and srcTags beside srcKinds, in a record's events and in the ring. Purely additive, and nothing
-- converts: a schema-2 verdict was filed by inference and a schema-2 slot kept only its sources'
-- kinds, so Catch's window, the reads and the other sources' IDs were never recorded and cannot be
-- derived; tools/replay.lua and tools/capture-report.lua read both forms. A schema-2 build now opens
-- this data read-only instead of recording old-form verdicts beside the new ones.
-- (The GDD's R1 persistent tank therefore moved to account schema 4, and after W1's account schema 4
-- below, to account schema 5.)
SavedData.accountMigrations[3] = function() end

-- Account schema 4 (W1 "Lantern", docs/design/asap-plan.md section 2.8): settings = { afk, sound }, the
-- account-wide "When AFK" and "Sounds" settings; export = { seq }, the AAQ 1 export line's sequence number;
-- and capture.afk, the AFK evidence list (P33-P35). The rest of W1 reads and updates these keys without
-- another schema change. As with account schemas 2 and 3, an additive change still bumps, so a schema-3 build
-- opens this data read-only. (The GDD's R1 persistent tank therefore becomes account schema 5.)
-- The migration makes each new key a table of the right shape and repairs a damaged value: an AFK choice other
-- than "pause" or "watch", a sound that is not a boolean, a seq that is not a whole number >= 0. It keeps every
-- valid value and touches nothing else in the capture; the defaults merge then fills whatever is missing.
local function wholeCount(v)
  return type(v) == "number" and v >= 0 and v < math.huge and v == math.floor(v)
end

-- settings.places (docs/design/ui-style.md Rule 6): by the global name of a window that UI/Kit.lua makes, or of the fishing row
-- (UI/LineRow.lua), the anchor that its last drag left it, { point, relativePoint, x, y }, to UIParent. The tank window is not here:
-- it keeps a layout of its own for each character. A new window of the kit adds its name here, or its place lasts only for the session.
local PLACED = { AzerothAquariumCodex = true, AzerothAquariumResidentCard = true, AzerothAquariumRoster = true,
  AzerothAquariumTripFrame = true, AzerothAquariumLine = true }
local ANCHOR = { TOPLEFT = true, TOP = true, TOPRIGHT = true, LEFT = true, CENTER = true, RIGHT = true, BOTTOMLEFT = true,
  BOTTOM = true, BOTTOMRIGHT = true }

-- An offset may lie on either side of its anchor. No number from 2^53 up is whole for certain (living-barrel.md section 1).
local function offset(v) return type(v) == "number" and v == math.floor(v) and math.abs(v) < 2 ^ 53 end

-- Whether place is what settings.places may hold for the window of this name: those four values and nothing else.
function SavedData.IsPlace(name, place)
  if not PLACED[name] or type(place) ~= "table" then return false end
  for key in pairs(place) do
    if key ~= "point" and key ~= "relativePoint" and key ~= "x" and key ~= "y" then return false end
  end
  return ANCHOR[place.point] == true and ANCHOR[place.relativePoint] == true and offset(place.x) and offset(place.y)
end

local function repairSettings(db)
  if type(db.settings) ~= "table" then db.settings = {} end
  local settings = db.settings
  if settings.afk ~= "pause" and settings.afk ~= "watch" then settings.afk = "pause" end
  if type(settings.sound) ~= "boolean" then settings.sound = true end
  if settings.verbosity ~= 0 and settings.verbosity ~= 1 then settings.verbosity = 1 end
  if type(settings.popups) ~= "boolean" then settings.popups = true end
  if type(settings.line) ~= "boolean" then settings.line = true end
  if type(settings.keep) ~= "table" then settings.keep = {} end
  -- A word that is no mode of this build stays: Sim/KeepRule.lua reads it as "rule" (living-barrel.md section 8).
  if type(settings.keep.mode) ~= "string" then settings.keep.mode = "rule" end
  if type(settings.places) ~= "table" then settings.places = {} end
  for name, place in pairs(settings.places) do
    if not SavedData.IsPlace(name, place) then settings.places[name] = nil end
  end
end

SavedData.accountMigrations[4] = function(db)
  repairSettings(db)
  if type(db.export) ~= "table" then db.export = {} end
  if not wholeCount(db.export.seq) then db.export.seq = 0 end
  if type(db.capture) ~= "table" then db.capture = {} end
  if type(db.capture.afk) ~= "table" then db.capture.afk = {} end
end

-- Account schema 5 (R1 "Living Barrel", docs/design/owner-forks.md#decided-tank-scope-2026-12-01): the one account-wide
-- aquarium is saved. The new tables stand beside capture, export and settings: seed, clock, wallet, keeper, counts, pity,
-- rested, kinship, aquarium, codex and logs, as ns.Game.newState makes them (docs/design/living-barrel.md section 1). The
-- settings gain verbosity, popups, keep and places. A schema-4 build now opens this data read-only.
-- The migration starts the tank from the catches in capture.catches (Sim/Seed.lua): the oldest four fish live in it and the
-- Codex counts them all. That is history only and pays nothing. capture and export stay exactly as they were found, damage
-- included, and so do the AFK choice and the sound when they are valid. Everything is built before the save changes. When
-- seeding fails, the tank starts empty and report.seed.failed keeps the reason; no later login tries again.
SavedData.accountMigrations[5] = function(db, report)
  local catches = type(db.capture) == "table" and db.capture.catches or nil
  local ok, state, info = pcall(function() return ns.Seed.living(catches) end)
  if not ok then
    state, info = ns.Game.newState(), { damaged = false, rows = 0, fish = 0, residents = 0, failed = tostring(state) }
  end
  for name, value in pairs(state) do db[name] = value end
  report.seed = info
  repairSettings(db)
end

-- Account schema 6 (the Line Home's words, docs/design/owner-forks.md#decided-line-home-2026-12-25): settings.line, whether the
-- fishing row is shown, and one more name in settings.places, the row's. A schema-5 build now opens this data read-only.
-- The migration shows the row and repairs a damaged value. The tank of a schema 5 save is Load's to mend, as at schema 5.
SavedData.accountMigrations[6] = function(db) repairSettings(db) end

local TANK_SCHEMA = 5 -- the first account schema with a saved tank

-- Whether an account save holds any table of the tank.
local function holdsTank(db)
  for name, new in pairs(ns.Game.newState()) do
    if type(new) == "table" and type(db[name]) == "table" then return true end
  end
  return false
end

-- Any number above ours counts as a newer addon's, a fraction too: such a save is never written to.
function SavedData.IsFuture(raw, currentSchema)
  return type(raw) == "table" and (tonumber(raw.schema) or 0) > currentSchema
end

-- Load(raw, defaultsFn, currentSchema, migrations) -> db, report
-- report = { created=bool, from=number|nil, to=number, applied={...}, future=bool, notes={...}, seed=table|nil }
--   notes: what ns.Game.repair mended in the living tank, one line each. For Main to record; nothing is printed here.
--   seed: only when migration 5 has just started the tank: Seed.living's info { damaged, rows, fish, residents }, and `failed`
--     with the reason when seeding failed. damaged alone is no diagnosis: it is also true when an old save never had a list
--     of catches. Main's own check of the history decides what the player is told.
-- A db written by a NEWER addon version is returned untouched with report.future = true;
-- callers must then treat it as read-only so a downgrade never destroys data.
function SavedData.Load(raw, defaultsFn, currentSchema, migrations)
  local report = { created = false, applied = {}, future = false, to = currentSchema, notes = {} }
  if type(raw) ~= "table" then
    report.created = true
    return defaultsFn(), report
  end
  local from = tonumber(raw.schema) or 0
  report.from = from
  if SavedData.IsFuture(raw, currentSchema) then
    report.future = true
    return raw, report
  end
  -- No build wrote a fraction or a number below 0, so nobody knows which schema it was: every migration looks at the save.
  if not wholeCount(from) then from = 0 end
  -- But no build below schema 5 saved a tank. An account that holds one has only lost its number, so no migration may start its
  -- tank again, or replace the damaged parts of its capture and export that a load at schema 5 leaves alone.
  if migrations == SavedData.accountMigrations and from < TANK_SCHEMA and holdsTank(raw) then from = TANK_SCHEMA end
  for v = from + 1, currentSchema do
    local m = migrations[v]
    if m then
      m(raw, report)
      report.applied[#report.applied + 1] = v
    end
    raw.schema = v
  end
  -- An account that had a tank already is mended at every load, whichever schema wrote it. Repair only the settings and the
  -- living tank here, so a damaged export counter or capture stays intact for recovery. Repair the tank before the merge, which
  -- would hand a save that lost `rested` its four starting hours again, and before anyone holds a table of it: repair replaces some.
  if from >= TANK_SCHEMA and migrations == SavedData.accountMigrations then
    repairSettings(raw)
    report.notes = ns.Game.repair(raw)
  end
  if migrations == SavedData.charMigrations then
    if type(raw.credit) ~= "table" then raw.credit = {} end
    local credit = raw.credit
    if type(credit.feats) ~= "table" then credit.feats = {} end
    for _, field in ipairs({ "fishing", "fishingBest" }) do
      local value = credit[field]
      if not wholeCount(value) or value < 1 or value >= 2 ^ 53 then credit[field] = nil end
    end
  end
  Util.mergeDefaults(raw, defaultsFn())
  raw.schema = currentSchema
  return raw, report
end
