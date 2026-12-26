// The addon's pure Lua files the tank page runs, in the order AzerothAquarium/AzerothAquarium.toc loads them
// (asap-plan.md section 3.4). scripts/copy-lua.mjs copies them unchanged into companion/lua/, and checks this order
// against the TOC at every build. Each is pure: Lua 5.1 builtins only, no WoW API (AGENTS.md).
export const LUA_FILES = Object.freeze([
  'Core/Init.lua',
  'Core/Util.lua',
  'Sim/Motion.lua',
  'Data/ModelCandidates.lua',
  'Data/Catalog.lua',
  'Data/Visuals.lua',
]);
