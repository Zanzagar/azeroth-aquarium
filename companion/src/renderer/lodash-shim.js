// The two lodash helpers wasmoon-lua5.1 uses (lodash.isArray and lodash.isPlainObject, in dist/index.mjs), so the page
// bundle needs no lodash (asap-plan.md Appendix A, S9). scripts/bundle.mjs points the bundler's "lodash" here.
// wasmoon asks isPlainObject only when it copies a JS object into Lua, which the page never does (sim.js passes Lua
// numbers and strings). One known difference from lodash: an object with its own Symbol.toStringTag reads as not plain
// here, because lodash looks past the tag.
const isPlainObject = (v) => {
  if (v === null || typeof v !== 'object' || Object.prototype.toString.call(v) !== '[object Object]') return false;
  const proto = Object.getPrototypeOf(v);
  return proto === null || proto === Object.prototype;
};

export default { isArray: Array.isArray, isPlainObject };
