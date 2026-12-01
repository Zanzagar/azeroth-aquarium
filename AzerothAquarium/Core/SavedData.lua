-- Pure SavedVariables schema handling: defaults, versioned migrations, future-schema safety.
-- Every schema bump adds migrations[N] (N = the version it migrates TO) and a test.
local _, ns = ...
local Util = ns.Util

local SavedData = {}
ns.SavedData = SavedData

SavedData.ACCOUNT_SCHEMA = 1
SavedData.CHAR_SCHEMA = 1

function SavedData.AccountDefaults()
  return {
    schema = SavedData.ACCOUNT_SCHEMA,
    capture = {
      enabled = true,   -- client-evidence capture (see Capture/Probe.lua); /aquarium capture off
      meta = {},
      apiPresence = {},
      events = {},      -- capped ring of recent raw event records
      catches = {},     -- capped list of structured fishing-catch records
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
