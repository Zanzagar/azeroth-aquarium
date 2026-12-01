-- Azeroth Aquarium: namespace bootstrap. Pure: no WoW API calls in Core/ or Sim/.
local ADDON_NAME, ns = ...

ns.name = ADDON_NAME
ns.VERSION = "0.1.0-dev"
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
