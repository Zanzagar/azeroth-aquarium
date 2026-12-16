-- Pure SavedVariables schema handling: defaults, versioned migrations, future-schema safety.
-- Every schema bump adds migrations[N] (N = the version it migrates TO) and a test.
local _, ns = ...
local Util = ns.Util

local SavedData = {}
ns.SavedData = SavedData

SavedData.ACCOUNT_SCHEMA = 4
SavedData.CHAR_SCHEMA = 2

function SavedData.AccountDefaults()
  return {
    schema = SavedData.ACCOUNT_SCHEMA,
    -- Account-wide settings (account schema 4). One value for every character
    -- (docs/design/owner-forks.md#decided-round3-defaults-2026-12-07).
    settings = {
      afk = "pause",    -- "When AFK": "pause" (the default) or "watch" (Keep watch); idle-progression.md K301
      sound = true,     -- "Sounds": every sound of ours behind one mute (docs/design/ui-style.md Rule 5)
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
end

function SavedData.CharDefaults()
  return { schema = SavedData.CHAR_SCHEMA }
end

-- migrations[N](db) upgrades a db at version N-1 to version N, in place.
SavedData.accountMigrations = {}
SavedData.charMigrations = {}

-- Character schema 2 (2026-12-01): ui.renderMode ("2d" | "scene" | "models") and ui.modelCap (a whole
-- number >= 0), the tank's look and model cap, which UI/TankWindow.lua reads with validation and
-- defaults. Schema-1 data holds neither key, so there is nothing to convert; the bump makes a
-- schema-1 build open such data read-only instead of rewriting it.
SavedData.charMigrations[2] = function() end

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

local function repairSettings(db)
  if type(db.settings) ~= "table" then db.settings = {} end
  local settings = db.settings
  if settings.afk ~= "pause" and settings.afk ~= "watch" then settings.afk = "pause" end
  if type(settings.sound) ~= "boolean" then settings.sound = true end
end

SavedData.accountMigrations[4] = function(db)
  repairSettings(db)
  if type(db.export) ~= "table" then db.export = {} end
  if not wholeCount(db.export.seq) then db.export.seq = 0 end
  if type(db.capture) ~= "table" then db.capture = {} end
  if type(db.capture.afk) ~= "table" then db.capture.afk = {} end
end

function SavedData.IsFuture(raw, currentSchema)
  return type(raw) == "table" and (tonumber(raw.schema) or 0) > currentSchema
end

-- Load(raw, defaultsFn, currentSchema, migrations) -> db, report
-- report = { created=bool, from=number|nil, to=number, applied={...}, future=bool }
-- A db written by a NEWER addon version is returned untouched with report.future = true;
-- callers must then treat it as read-only so a downgrade never destroys data.
function SavedData.Load(raw, defaultsFn, currentSchema, migrations)
  local report = { created = false, applied = {}, future = false, to = currentSchema }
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
  for v = from + 1, currentSchema do
    local m = migrations[v]
    if m then
      m(raw)
      report.applied[#report.applied + 1] = v
    end
    raw.schema = v
  end
  -- Current accounts skip migration. Repair only the Settings controls' backing
  -- table here so a damaged export counter or capture stays intact for recovery.
  if from == currentSchema and migrations == SavedData.accountMigrations then repairSettings(raw) end
  Util.mergeDefaults(raw, defaultsFn())
  raw.schema = currentSchema
  return raw, report
end
