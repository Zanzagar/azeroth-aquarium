-- Rested hours: a pool that raises production, what fills it and what spends it. Pure. r is the saved table, in hundredths of
-- an hour. Shape: docs/design/living-barrel.md section 1, `rested`. Rules: docs/design/gdd.md:210-211 (K31, K32) and :615-622.
-- Filled, up to 8 hours, while the player is away or rests: docs/design/owner-forks.md#decided-away-2026-12-01, "Rested bonus, no
-- decay". Spent as docs/design/owner-forks.md#decided-rested-spend-2026-12-01 says: "Only while fishing". The caller answers for
-- ns.readOnly. Every second and time that comes in is a whole number, and what fills the pool goes by the server's time.
-- Saved from R2 on, each absent until there is one: r.gain, 0 to 287, the units of a hundredth that is not full yet, and
-- clock.lastResting = true, beside the clock's lastLogout.
local _, ns = ...

local Rested = {}
ns.Rested = Rested

-- The seconds of fishing that use up a hundredth of an hour.
local function centiHour() return 36 / ns.K.K32.usedPerHour end

function Rested.new() return { centiHours = ns.K.K31.newInstall * 100, sec = 0 } end

-- sec real seconds pass. Returns what production is multiplied by in them: 1.5 while fishing with hours left, else 1.
-- A step that begins on rested time is paid as rested to its end, so the last second of the pool still pays.
function Rested.spend(r, sec, fishing)
  if not fishing or r.centiHours <= 0 then return 1 end
  local used = r.sec + sec
  r.centiHours, r.sec = r.centiHours - math.floor(used / centiHour()), used % centiHour()
  if r.centiHours <= 0 then r.centiHours, r.sec = 0, 0 end
  return ns.K.K32.production
end

-- A hundredth is 288 seconds away, or 144 at rest (K31). So a second away is 1 unit, one at rest 2, and 288 units fill it.
local function perHundredth() return 36 * ns.K.K31.loggedOutHoursPerRested end

-- What is beyond the cap is lost, with its remainder. Returns the hundredths gained.
local function fill(r, seconds, resting)
  local K31, each = ns.K.K31, perHundredth()
  local units = resting and seconds * K31.loggedOutHoursPerRested / K31.restingHoursPerRested or seconds
  local total, had, max = (r.gain or 0) + units, r.centiHours, K31.cap * 100
  r.centiHours = math.min(had + math.floor(total / each), max)
  r.gain = r.centiHours < max and total % each or 0
  return r.centiHours - had
end

-- A character logs out at server time `now`, 0 when nobody knows it. resting: in an inn or a city (IsResting). Both go into the
-- account's clock, because the pool is the account's and any character can be the next to log in.
function Rested.loggedOut(_, clock, now, resting)
  clock.lastLogout, clock.lastResting = now, resting and true or nil
end

-- Any character logs in at server time `now`. Returns the hundredths gained, for the login ledger. It takes the logout out of the
-- clock, so that no absence pays twice: whoever else needs lastLogout reads it before. A login at an earlier time than the
-- logout, or at 0, earns nothing and leaves everything as it is, so the caller can ask again when it knows the time.
function Rested.loggedIn(r, clock, now)
  local left = clock.lastLogout
  if left == 0 or now < left then return 0 end
  local gained = fill(r, now - left, clock.lastResting == true)
  clock.lastLogout, clock.lastResting = 0, nil
  return gained
end

-- So many seconds go by online in a rest area. Returns the hundredths gained. They are real seconds of the server's time, never
-- played ones: the pool fills while the player is AFK or the Watch view is up, and the played clock stands still then
-- (docs/design/idle-progression.md:165, K301). So nothing that a pause stops may call this: not Game:Tick, nor what calls it.
-- And a pause that begins within 5 minutes of a cast leaves Clock.isFishing true to its end, since that goes by the played
-- clock: pass fishing = false while the tank is paused.
function Rested.resting(r, seconds, fishing)
  if fishing or seconds < 0 then return 0 end
  return fill(r, seconds, true)
end

-- The hours left. The hundredth in use counts as a whole one.
function Rested.hours(r) return r.centiHours / 100 end

-- A number a save may hold (living-barrel.md section 1).
local function sound(v) return type(v) == "number" and v >= 0 and v < 2 ^ 53 and v == math.floor(v) end

-- Mends a pool out of a save where it stands. Returns a list of notes, empty when nothing was wrong. No repair grants
-- anything (living-barrel.md section 7): lost hours stay lost, of a hundredth in use only the last second is left, and one
-- that was filling starts again.
function Rested.repair(r)
  local notes, max = {}, ns.K.K31.cap * 100
  local function mend(field, value)
    r[field] = value
    notes[#notes + 1] = "rested." .. field .. " was damaged: now " .. value
  end
  if not sound(r.centiHours) then
    mend("centiHours", 0)
  elseif r.centiHours > max then
    mend("centiHours", max)
  end
  local last = r.centiHours > 0 and centiHour() - 1 or 0
  if not sound(r.sec) or r.sec > last then mend("sec", last) end
  local most = r.centiHours < max and perHundredth() - 1 or 0
  if r.gain ~= nil and not (sound(r.gain) and r.gain <= most) then mend("gain", 0) end
  return notes
end
