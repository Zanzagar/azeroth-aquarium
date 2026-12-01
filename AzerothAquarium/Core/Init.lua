-- Azeroth Aquarium: namespace bootstrap. Pure: no WoW API calls in Core/ or Sim/.
local ADDON_NAME, ns = ...

ns.name = ADDON_NAME
-- The packager replaces the token below with the release tag (e.g. v0.2.0). An unpackaged
-- checkout keeps the token, so it reports as a dev build.
local version = "@project-version@"
ns.VERSION = version:find("^@") and "dev" or version
ns.INTERFACE = 16001 -- WoW Forever 1.60.1 (verified from installed addons' TOCs, 2026-12-01)

-- Modules register here so Main can initialise them in a known order.
ns.modules = {}
ns.moduleOrder = {}

function ns.RegisterModule(name, mod)
  assert(type(name) == "string" and name ~= "", "module name required")
  assert(ns.modules[name] == nil, "module registered twice: " .. name)
  ns.modules[name] = mod
  ns.moduleOrder[#ns.moduleOrder + 1] = name
  return mod
end
