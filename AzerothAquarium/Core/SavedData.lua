-- Pure SavedVariables schema handling: defaults, versioned migrations, future-schema safety.
-- Every schema bump adds migrations[N] (N = the version it migrates TO) and a test.
local _, ns = ...
local Util = ns.Util

local SavedData = {}
ns.SavedData = SavedData

SavedData.ACCOUNT_SCHEMA = 3
SavedData.CHAR_SCHEMA = 2

function SavedData.AccountDefaults()
  return {
    schema = SavedData.ACCOUNT_SCHEMA,
    capture = {
      enabled = true,   -- client-evidence capture (see Capture/Probe.lua); /aquarium capture off
      meta = {},
      apiPresence = {},
      events = {},      -- capped ring of recent raw event records
      catches = {},     -- capped list of structured fishing-catch records
      windows = {},     -- capped per-loot-window traces (Capture/Probe.lua, account schema 2)
      errors = {},      -- our own Lua errors, deduplicated (Capture/Probe.lua, account schema 2)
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
-- (The GDD's own "schema 2" for R1's persistent tank therefore moved up; after account schema 3 below,
-- it is account schema 4.)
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
-- (The GDD's R1 persistent tank therefore becomes account schema 4.)
SavedData.accountMigrations[3] = function() end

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
  if from > currentSchema then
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
  Util.mergeDefaults(raw, defaultsFn())
  raw.schema = currentSchema
  return raw, report
end
