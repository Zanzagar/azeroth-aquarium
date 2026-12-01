-- Minimal pure-Lua stand-in for LuaFileSystem, enough for luacheck on POSIX.
-- (Our Lua 5.1 is built without dlopen, so the C module cannot load.)
local lfs = { _VERSION = "LuaFileSystem 1.8.0 (pure-Lua shim)" }
local function q(s) return "'" .. tostring(s):gsub("'", "'\\''") .. "'" end
local function ok(cmd) local r = os.execute(cmd .. " >/dev/null 2>&1"); return r == 0 or r == true end
function lfs.currentdir()
  local p = io.popen("pwd"); local d = p:read("*l"); p:close(); return d
end
function lfs.attributes(path, what)
  local mode
  if ok("test -d " .. q(path)) then mode = "directory"
  elseif ok("test -e " .. q(path)) then mode = "file"
  else return nil, "cannot obtain information from file '" .. tostring(path) .. "'" end
  local mtime = 0
  local p = io.popen("stat -c %Y " .. q(path) .. " 2>/dev/null")
  if p then mtime = tonumber(p:read("*l") or "0") or 0; p:close() end
  local attrs = { mode = mode, modification = mtime }
  if type(what) == "string" then return attrs[what] end
  return attrs
end
function lfs.dir(path)
  local p = io.popen("ls -a " .. q(path) .. " 2>/dev/null")
  return function()
    local l = p and p:read("*l")
    if not l and p then p:close(); p = nil end
    return l
  end
end
function lfs.mkdir(path)
  if ok("mkdir " .. q(path)) then return true end
  return nil, "cannot create directory"
end
return lfs
