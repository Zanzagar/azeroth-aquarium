-- Minimal test library (no dependencies). Test files receive it as their chunk argument:
--   local T = ...
--   T.describe("thing", function() T.it("works", function() T.eq(1, 1) end) end)
local T = { passed = 0, failed = 0, failures = {}, stack = {} }

local function fmt(v)
  if type(v) == "string" then return string.format("%q", v) end
  return tostring(v)
end

function T.describe(name, fn)
  T.stack[#T.stack + 1] = name
  fn()
  T.stack[#T.stack] = nil
end

function T.it(name, fn)
  local full = table.concat(T.stack, " > ") .. " > " .. name
  local ok, err = xpcall(fn, debug.traceback)
  if ok then
    T.passed = T.passed + 1
  else
    T.failed = T.failed + 1
    T.failures[#T.failures + 1] = { name = full, err = err }
  end
end

function T.eq(actual, expected, msg)
  if actual ~= expected then
    error((msg or "eq") .. ": expected " .. fmt(expected) .. ", got " .. fmt(actual), 2)
  end
end

function T.near(actual, expected, eps, msg)
  eps = eps or 1e-9
  if not (type(eps) == "number" and eps >= 0) then error("near: a tolerance of " .. fmt(eps), 2) end
  -- Asks what is near, not what is far, for a NaN is neither. Two infinities are the same, but their difference is a NaN.
  local isNear = type(actual) == "number" and (actual == expected or math.abs(actual - expected) <= eps)
  if not isNear then
    error((msg or "near") .. ": expected " .. fmt(expected) .. " +/- " .. eps .. ", got " .. fmt(actual), 2)
  end
end

function T.truthy(v, msg) if not v then error(msg or "expected a truthy value", 2) end end
function T.falsy(v, msg) if v then error((msg or "expected a falsy value") .. ", got " .. fmt(v), 2) end end

local function deepEq(a, b, path)
  if type(a) ~= type(b) then return false, path .. ": type " .. type(a) .. " vs " .. type(b) end
  if type(a) ~= "table" then
    if a ~= b then return false, path .. ": " .. fmt(a) .. " vs " .. fmt(b) end
    return true
  end
  for k, v in pairs(a) do
    local ok, where = deepEq(v, b[k], path .. "." .. tostring(k))
    if not ok then return false, where end
  end
  for k in pairs(b) do
    if a[k] == nil then return false, path .. "." .. tostring(k) .. ": missing on the left" end
  end
  return true
end

function T.deepEq(actual, expected, msg)
  local ok, where = deepEq(actual, expected, "value")
  if not ok then error((msg or "deepEq") .. ": " .. where, 2) end
end

function T.raises(fn, pattern, msg)
  local ok, err = pcall(fn)
  if ok then error((msg or "raises") .. ": expected an error", 2) end
  if pattern and not tostring(err):find(pattern) then
    error((msg or "raises") .. ": error " .. fmt(tostring(err)) .. " does not match " .. fmt(pattern), 2)
  end
  return err
end

function T.loadFile(path)
  local chunk, err = loadfile(path)
  if not chunk then
    T.failed = T.failed + 1
    T.failures[#T.failures + 1] = { name = path, err = err }
    return
  end
  T.stack = { path:match("([^/]+)%.lua$") or path }
  local ok, runErr = xpcall(function() chunk(T) end, debug.traceback)
  if not ok then
    T.failed = T.failed + 1
    T.failures[#T.failures + 1] = { name = path .. " (top level)", err = runErr }
  end
  T.stack = {}
end

function T.report()
  for _, f in ipairs(T.failures) do
    io.write("FAIL ", f.name, "\n", tostring(f.err), "\n\n")
  end
  io.write(string.format("%d passed, %d failed\n", T.passed, T.failed))
  return T.failed == 0
end

return T
