// The tank page's sim: the addon's own pure Lua, run unchanged in PUC Lua 5.1 compiled to WASM by wasmoon-lua5.1
// (asap-plan.md section 3.4). The six files of lua-files.js load in the TOC's order, each called with the addon's name
// and one shared namespace table, as the client calls them. Swimmers come from Sim/Motion, bodies from
// Data/Visuals and names from Data/Catalog.
//
// How positions reach JS (asap-plan.md Appendix A, S10). wasmoon-lua5.1 1.18.13 pins every Lua table it hands to JS in
// Lua's registry until JS calls $destroy() on it, and nothing calls that for you, so a fresh table per frame grows the
// Lua heap without bound. Here the driver makes ONE frame table when the VM starts, every step writes each swimmer's
// x, y, z and facing into it, and JS reads it through the one proxy it took at the start, with $detach(DictType.Array).
// JS never walks a Lua table field by field, and never passes a JS array into Lua: wasmoon makes a 0-based table of it.
// Each resident goes in as plain numbers and a string, and its look comes back as one string (a multi-return would
// reach JS as its first value only).

import { LUA_FILES } from './lua-files.js';

// The most swimmers drawn. The addon's tank holds 12 today and about 123 at v1.0 (asap-plan.md S2); a damaged or
// hand-made export with thousands of residents must not stall the page.
export const MAX_SWIMMERS = 256;

// wasmoon-lua5.1's DictType.Array (dist/index.d.ts): $detach returns a JS array that keeps Lua's 1-based indices.
const DICT_ARRAY = 0;

// The driver: our own Lua, run once per VM before the addon's files. It defines the global functions the sim calls.
// test/drivers/sim-native.lua runs this same text on native Lua 5.1, so the two can be compared digit for digit.
export const DRIVER_LUA = String.raw`
local ADDON, MIDWATER, UNKNOWN = "AzerothAquarium", "midwater", "Unknown fish"
local ns, swimmers, rng = {}, {}, nil
local frame = {}
aaqFrame = frame

-- Each file is called as the client calls it: with the addon's name and the shared namespace table.
function aaqLoad(name, src)
  local chunk, err = loadstring(src, "@" .. name)
  if not chunk then error(err, 0) end
  chunk(ADDON, ns)
end

local function put(i, s)
  local k = (i - 1) * 4
  frame[k + 1], frame[k + 2], frame[k + 3], frame[k + 4] = s.x, s.y, s.z, s.facing
end

-- A new tank: a fresh random stream from the seed, no swimmers, an empty frame.
function aaqReset(seed)
  rng = ns.Motion.newRng(seed)
  swimmers = {}
  for k = #frame, 1, -1 do frame[k] = nil end
end

-- One resident. An unknown style swims as midwater; a body Visuals cannot give is "" (the page's generic body).
-- Returns "archetype<TAB>style<TAB>scale<TAB>name".
function aaqAdd(item, q, style)
  if not ns.Motion.STYLES[style] then style = MIDWATER end
  local s = ns.Motion.newSwimmer(rng, style)
  local look = ns.Visuals.Resolve({ itemID = item, quality = q })
  local entry = ns.Catalog.byID[item]
  s.item, s.q = item, q
  s.name = entry and entry.name or UNKNOWN
  s.archetype = look and look.archetype or ""
  s.scale = look and look.scale or 1
  swimmers[#swimmers + 1] = s
  put(#swimmers, s)
  return s.archetype .. "\t" .. style .. "\t" .. string.format("%.17g", s.scale) .. "\t" .. s.name
end

function aaqStep(dt)
  local step = ns.Motion.step
  for i = 1, #swimmers do
    step(swimmers[i], dt, rng)
    put(i, swimmers[i])
  end
end

-- Every swimmer's state as text, one line each, numbers to 17 significant digits (never %d, which the client's
-- 32-bit C long breaks past 2^31: AzerothAquarium/Capture/SelfTest.lua:21-22).
function aaqDigest()
  local out = {}
  for i, s in ipairs(swimmers) do
    out[i] = string.format("%.17g\t%.17g\t%s\t%s\t%.17g\t%s\t%.17g\t%.17g\t%.17g\t%.17g",
      s.item, s.q, s.styleName, s.archetype, s.scale, s.name, s.x, s.y, s.z, s.facing)
  end
  return table.concat(out, "\n")
end

function aaqMemoryKB() return collectgarbage("count") end
`;

const toItem = (v) => (Number.isFinite(Number(v)) ? Number(v) : 0);

// Appendix B's quality rule: a whole number from 0 to 5, Common (1) when missing.
function toQuality(v) {
  const q = Math.floor(Number(v));
  return Number.isFinite(q) ? Math.min(5, Math.max(0, q)) : 1;
}

// createSim({ Lua, wasmUri, readLua, seed }) -> sim
//   Lua      wasmoon-lua5.1's Lua class;
//   wasmUri  the bundled liblua5.1.wasm. Required: without it the package's page build downloads its WASM from
//            unpkg.com (S9), which the page must never do;
//   readLua  (name) -> the text of one file of LUA_FILES;
//   seed     a whole number for Sim/Motion's random stream (Motion.newRng).
// sim.setResidents(list) builds one swimmer per resident and returns their looks: { item, q, style, archetype,
//   scale, name }, archetype null when Visuals gives no body.
// sim.step(dt) advances every swimmer dt seconds and returns their positions: x, y, z and facing per swimmer, in a
//   Float64Array that the next setResidents or step overwrites. A dt that is not a positive number moves nothing.
export async function createSim({ Lua, wasmUri, readLua, seed } = {}) {
  if (typeof wasmUri !== 'string' || wasmUri === '') {
    throw new TypeError('createSim needs wasmUri, the bundled liblua5.1.wasm: without it wasmoon downloads its own');
  }
  if (typeof readLua !== 'function') throw new TypeError('createSim needs readLua(name)');
  if (!Number.isSafeInteger(seed)) throw new TypeError('createSim needs a whole-number seed');

  const lua = await Lua.create({ customWasmUri: wasmUri });
  let calls;
  try {
    await lua.doString(DRIVER_LUA);
    const load = lua.global.get('aaqLoad');
    for (const name of LUA_FILES) {
      const src = readLua(name);
      if (typeof src !== 'string') throw new Error(`readLua gave no text for ${name}`);
      load(name, src);
    }
    calls = {
      reset: lua.global.get('aaqReset'),
      add: lua.global.get('aaqAdd'),
      step: lua.global.get('aaqStep'),
      digest: lua.global.get('aaqDigest'),
      memoryKB: lua.global.get('aaqMemoryKB'),
    };
  } catch (err) {
    lua.global.close();
    throw err;
  }
  const frame = lua.global.get('aaqFrame');
  let positions = new Float64Array(0);

  function readFrame() {
    const values = frame.$detach(DICT_ARRAY);
    const expected = positions.length === 0 ? 0 : positions.length + 1;
    if (values.length !== expected) throw new Error(`the frame table holds ${values.length - 1} values, not ${positions.length}`);
    for (let k = 0; k < positions.length; k += 1) positions[k] = values[k + 1];
  }

  return {
    setResidents(list) {
      if (!Array.isArray(list)) throw new TypeError('setResidents takes an array of residents');
      calls.reset(seed);
      const looks = list.slice(0, MAX_SWIMMERS).map((r) => {
        if (r === null || typeof r !== 'object') throw new TypeError('a resident must be an object');
        const item = toItem(r.item);
        const q = toQuality(r.q);
        const [archetype, style, scale, ...name] = calls.add(item, q, typeof r.style === 'string' ? r.style : '').split('\t');
        return { item, q, style, archetype: archetype || null, scale: Number(scale), name: name.join('\t') };
      });
      positions = new Float64Array(looks.length * 4);
      readFrame();
      return looks;
    },
    step(dt) {
      if (Number.isFinite(dt) && dt > 0 && positions.length > 0) {
        calls.step(dt);
        readFrame();
      }
      return positions;
    },
    digest: () => calls.digest(),
    memoryKB: () => calls.memoryKB(),
    close: () => lua.global.close(),
  };
}
