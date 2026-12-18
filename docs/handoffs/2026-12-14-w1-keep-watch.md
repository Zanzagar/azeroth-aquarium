# W1 Keep watch, the separate loot report and DC1 Spyglass

Codex (GPT-6), 2026-12-13 to 2026-12-17, session `01a271bf-7cc8-7163-a3a6-d98ae3751e28`.

## Start here

The in-game build `eb6cc57` is on main and installed. The owner chose to gate the addon separately
on December 16. The W1 client branch at `6d9464f` carries the original three slices and their repairs.
The Windows companion is still on `side/dc1-spyglass`. Read `STATE.md`, `docs/agents/map.md` and the
December 13 takeover for DC1, cards and the runner.

The client has loaded W1. Check for the **AFK records** count
in `/aquarium capture` and follow `/aquarium checklist`. The version can still read `dev`.
If capture is off, use `/aquarium capture on` and `/reload` to record login. A damaged catch list
means new catches last only this session and export is paused. Preserve the save for recovery.
After `/aquarium reloadtest`, pull with `tools/capped.sh make captures` before `/aquarium selftest`
replaces the login evidence. For P35, move just before each `/afk`, wait five minutes and check Escape
on the first automatic view and movement on the second. Open Watch manually for the `/camp` countdown.
Pull again after logout and repeat the AAQ 1 check with a populated tank.

## December 17 evening

W1 remains installed at `eb6cc57`. This evening’s work did not change the deployed
addon or the owner's Windows settings. No additional **client-verified** results.
The owner can review the private pages while work continues. Wait for the
returned choices before changing progression.

- **WSL-verified** on both worktrees. The addon files matched `eb6cc57`.
  Catch matched `7f9dbc9`. **Stub-verified** replays of both client captures
  returned 343 and 400 NO-VERDICT windows on each branch with no mismatches.
  Use main’s absolute fixture paths. Lantern predates the second fixture.
  None of these windows establishes a fishing result.
- **WSL-verified** in Spyglass. `ff37246` gives battery checks their own
  minute timer, including during stalled directory searches. `be01ae4`
  keeps polling the displayed save if the folder or the file cannot be
  read. If only the active file lookup fails, Status offers other readable
  saves. A failed directory search returns no choices. The Node suites passed
  622 and 624 tests with no skips and caught four and six mutations.
  **Stub-verified** with 1,253 Lua tests on each. Lint was clean across 60
  files. See `session-1217/next-milestones/{powerclock-a,lookupeve-a}`.
- **Stub-verified** in Lantern. A request can coincide with an unrecorded
  second channel start. In the two-request fixture a replacement can explain
  a missing receipt, but continuing the first cast requires a copy. Keep both
  windows and withhold the score. The matching copy is the clean control.
  The owner chose “receipt timing uncertain” when both histories fit.
  An impossible receipt or missing evidence of a second cast still warrants
  the damage warning. The wording is in a separate draft.
- **Stub-verified** in Lantern. The fifth pinned review of `band2052g`
  split the work again. All three claims reproduced. Two additions cannot
  both cross the same clock boundary. A new channel can only shorten the
  age. An opening after a gap gives an independent lower bound on later
  chat. See `session-1217/evening-2052/fifth-red2` and `order/trial3.log`.
  The earlier stress check on `band2052g` retained all 400 windows in
  each list. A consistent list scored in 0.32 CPU seconds. A contradiction
  in the final age withheld scores in 0.33 CPU seconds.
- **Stub-verified** in `finalread2052b`. Both expiry findings reproduced
  and the first split caught 16 mutations. One run missed the 5 ms login
  target at 5.5 ms. All eight login tests passed in isolation and the
  unchanged full suite passed all 2,292 tests on rerun. **WSL-verified**
  with clean lint and 17,416 unchanged lines across the three saved reports.
  The initial timing failure is preserved in `evening-2052/slow-login`.
  The review flagged two further histories where later observations
  decide between reusing a channel and replacing it after expiry.
  Both reproduced in `evening-2052/silent/red-c.out` and the two
  targeted checks passed on the next draft, `finalread2052c`.
  An independent verifier also found a silent pause can hide a START
  before expiry. **Stub-verified** with the recorder in `evening-2052/silent-gap`.
  Under a silent pause the draft kept both windows visible and used
  “receipt timing uncertain” without scoring. Continuous recording scored
  in both controls. See `evening-2052/silent/green-c`.
- **Stub-verified** on `finalread2052d2`. All 2,300 tests passed and 30
  mutations were caught. A regression in the first draft dropped an earlier
  clock bound across two channel starts. Keep that check. In 162 recorder
  trials all 54 paused histories retained both windows without scoring and
  the 108 continuous controls scored. Check `evening-2052/silent/all-rows.result`.
  **WSL-verified** with clean lint and unchanged output on the three captures.
  The report branch still needs review before publishing.
- **WSL-verified** in the Spyglass account selection draft `auct-d`.
  The five findings on `auct-c` reproduced in `auct-d-red.log`. After the
  fixes, 674 Node tests passed with zero skips and 62 mutations were caught.
  **Stub-verified** with 1,253 Lua tests. No change to Windows settings.
  See `session-1217/next-milestones`. Three further races reproduced in
  `auct-e-red2.log` after review. With the new checks all 151 shell tests
  passed. `auct-e` passed 678 Node tests without skips and caught all
  67 mutations. **Stub-verified** with 1,253 Lua tests. Preserve the
  interleaving cases in the next split. The fifth review found four more
  races. All reproduced in `next-milestones/auct-split-red.log`. The frozen
  source and the four failing tests are in `evening-2052/auto-split`.
  Start with direct poll errors. Keep automatic selection separate from
  the pinned picker. Verify both files before committing a switch and
  protect picker timestamps when an older search finishes last.
- For the remaining report changes use `session-1217/evening-2052/queue4`.
  Each pair is `<name>.lua` and `<name>-tests`. The runners ending in
  `-suite` have absolute paths. Start with `order`, then `elapsed`,
  `dispatch`, `window`, `prefix` and `wording`. Carry forward any later
  fixes to the branch. The wording stage extends the local spare-request
  check to the full request history. The elapsed test keeps a five-second tie after
  the age `7 + 3/65536` is saved at 16 significant digits. Carry the
  remaining duration separately across starts. See `evening-2052/elapsed`.
  **Stub-verified** with 1,129 focused cases for order and 1,154 through
  wording. The earlier `queue1` draft caught nine mutations. **WSL-verified** with
  clean lint and 17,416 unchanged report lines for both. The drafts need
  separate pinned reviews and the full report merge gate.

## December 17 afternoon

The owner has deferred fishing. The last installed build is still W1. Use
[the milestone examples](../design/milestone-readiness.md) for planning. R1 and
the Catch changes wait for P1. DC2 needs the DC1 desktop report.

- **Stub-verified.** The Watch verifier exercised 182 existing cases and
  38 further transitions around 300 seconds. Clicking the ordinary tank’s close button
  counts as presence. Closing Watch during AFK leaves the tank paused. No new client result.
- **WSL-verified.** The full-access probe passed nine checks with CLI 0.178.0.
  The earlier setup notes use CLI 0.177.4. **Stub-verified** with 83 synthetic guard cases.
- **Stub-verified.** Lantern `8b3d0a7` passed 2,281 tests, including a lone
  opening with an impossible age. All four named mutations failed as intended.
  **WSL-verified** with clean lint and 17,416 identical lines from three captures.
  The window and snapshot draft split after five passes. The remaining work
  separates channel timing, spending a request once and requests visible only
  in the general log. See the report queue below.
- **Stub-verified.** At `1299bbb` only loot reads may carry `channelAge` and
  `channelSpell` in the window log. `75f95b2` checks all six event rows in order
  against the complete clean text, both clean scores and the absence of
  scores, pipeline totals and open questions on damage. Each passed 2,283
  tests. The two slices caught four and twelve named mutations respectively.
  **WSL-verified** with clean lint and all 17,416 capture lines unchanged.
- **WSL-verified.** Spyglass `76af6c8` passed 611 companion tests. `0f3e1b0`
  passed 614. The app preserves unreadable settings on startup, including
  invalid UTF-8, a double byte-order mark and a file created by an editor during
  first launch. A temporary write error has a separate retry warning.
- **WSL-verified** in `session-1217/next-milestones/frozen-trial1` over main
  `f080580`. Electron drew both fixture fish. The Windows x64 zip passed
  integrity, file inventory and fuse checks. The suites passed with zero skips
  in the companion. **Stub-verified** with 1,253 Lua tests, 343 and 400
  NO-VERDICT windows and no mismatches. Catch matches `7f9dbc9`.
  The frozen and built-in reviews found blockers. Keep this trial private.
- **WSL-verified.** `08fa3b6` lists the sources allowed in the package and
  sets the Node minimum to 22.12.0 based on the lockfile. `a8e83c9` checks
  the same 40 app files in clean and cluttered builds. Each passed 615 tests on
  Node 26 and killed six named mutations. No test on Node 22 or Windows yet.
- **WSL-verified.** At `9e2d13b` a successful file check updates the time and
  modification stamp for the active watch, even if the contents stayed the same.
  A late check on the previous account cannot update its replacement. All 619
  Node tests passed with no skips and six named mutations failed as intended.
  **Stub-verified** with 1,253 Lua tests. Lint was clean across 60 files.
- **WSL-verified.** At `e009a61` the directory reader distinguishes a failed
  listing or a denied lookup of the watched file from a missing save. The
  old callers still get the sorted list. All 621 Node tests passed with
  zero skips. Five named mutations failed as intended. **Stub-verified**
  with 1,253 Lua tests. Lint was clean across 60 files. The automatic
  account switch still needs the separate scheduling and selection changes.
- **DC1 follow-up.** Read the last findings in `frozen-trial1.txt` and
  `frozen-trial1.builtin`. Reproduce before changing code. Check automatic
  account discovery within five seconds, the account picker, future settings
  versions and the existing screensaver after a failed installation. For
  removal, check both identity and local paths, recheck the selection, and
  preserve unverified settings with advice in Status.
- **WSL-verified** on unpublished drafts. After the fifth discovery review,
  four cases reproduced in `afternoon/gate/late-search.red`. The first
  `refresh-a` draft passed 634 Node tests and 22 named mutations. Through
  `refresh-d` the companion passed 646 Node tests and caught 36 named mutations.
  The new tests include denied folder and file reads, delayed searches and
  alphabetical ties. A static verifier traced manual selection of a readable
  account while the active file is inaccessible.
- **WSL-verified** on the fifth draft only. `refresh-e` passed 650 Node tests
  and caught 40 mutations. All three findings reproduced in `refresh-split-red.log`.
  A later search could still switch to a vanished account. A pinned search
  could discard readable alternatives. The backup test failed to stall the
  intended file read. The directory reader is now a separate reviewed commit.
  The next draft passed 654 Node tests with no skips in a disposable copy of
  `e009a61` under `afternoon/gate/scan-ready`. See `next-milestones/scan-ready.log`.
  The three changed files are `companion/src/main/{poller,shell}.js` and
  `companion/test/main/shell.test.js`. Split scheduling from account selection.
  Preserve the interleaving tests. Repeat mutation checks and reviews before
  committing. Do not apply the older complete diff over the directory reader.
- **WSL-verified** on the separate installer draft. `fallback-e` passed
  642 Node tests and 17 named mutations with disposable files and simulated
  Windows responses. All four findings from the fifth review reproduced in
  `afternoon/gate/placement/installer-races.red`. Split this work before
  continuing. Serialize repair and installation in each process. Verify
  ownership before cleaning up a temporary file. Confirm the owner's policy
  for concurrent placement and restoring an earlier screensaver if the final
  file cannot be read. Keep Windows settings unchanged during these checks.
- **Stub-verified** in `session-1217/afternoon/gate`. If settings disappear
  or become damaged while two windows are open, a later edit can restore the
  older account. A borderless tank with no tray can be left without an exit.
  Two windows can overwrite one another’s fallback. See `red`, `delete.red`,
  `updates.red` and `picker.red`. Confirm the owner’s choices for these cases, the automatic
  picker option and concurrent removal before the next full gate.
- **Stub-verified.** The unpublished `next-milestones/deliver-d.diff` retries a failed
  tank update separately from the save reader. The four failures in `gate/repro-d.result`
  still need attention. Preserve window bounds if the old tank disappears, make warning
  text safe when an error cannot be converted to a string, and wait for snapshot delivery
  before telling the tank its save is healthy. The retry policy for a permanently
  unavailable renderer needs the owner’s decision. Keep this work separate from search.
- **WSL-verified** in disposable directories. Stale lock cleanup deleted unrelated
  files. `gate/lock-b-red.diff` preserves the first fix and five further failing
  cases. Keep the tests for redirects, hard links, reused process numbers,
  partial cleanup and invalid IDs. The first patch needs more work.
- The owner chose private HTML for U1–U12. Keep the pages and answers outside
  Git. No recommendation is an owner decision. **WSL-verified** with headless
  Chromium, isolated sample answers, local persistence, a text export and the
  three offline views down to 320 pixels. The demonstration uses sample fish.
  Open `pages/choices.html` and `pages/brookwater.html` in the scratch root.
  The supporting browser walkthroughs live in `session-1217/afternoon`.

## December 17 Spyglass

The owner asked to proceed with the next major milestones. DC1 can advance while
the client checklist and the offline report remain open. Use the Spyglass
worktree and the rules in main. Keep Lantern separate.

- **WSL-verified.** Scratch under `~/.cache/azeroth-aquarium-scratch/session-1217/next-milestones/`.
  Before editing, compared `before.tar` with the worktree. The full diff matched the second
  approved screensaver pass at SHA-256 prefix `34cea03854b75f20`. Removed the three stale
  scratch links after verifying their targets. See `screensaver.report.md`.
- The approved shell and screensaver snapshots are on GitHub at `9a32179` and `f65b9fb`.
  Merged W1 into Spyglass to keep the published history intact. Commit `ca7c961` checks
  both water colors against the named W1 constants. The Watch tests check the applied
  gradient. All three palette mutations failed as intended.
- **Stub-verified** at `ca7c961` with 1,253 Lua tests. **WSL-verified** with 566 companion
  tests and clean luacheck in 60 files. All six cross-codec tests passed. A read-only
  verifier checked the three reference frames and 64 additional payloads.
- **WSL-verified** on the companion branch. The bundled page test at `9054f20`
  checks night water, movement and changes in frame rate.
- **Stub-verified** at `05acd19`. The simulated keypress came at 10,960 ms, before both
  power checks stalled at 11,500 and 12,300 ms. Detection was delayed through both stalls.
  The Electron idle clock reports whole seconds. Check real input near screensaver startup.
- The owner chose to preserve an unverified Windows selection and give manual
  instructions. At `ff71367` and `587a659` removal stops on a registry error.
  **Interop-observed** on read-only queries. A missing value returns exit 1.
  **Stub-verified** with simulated deletion on a real listing and a copy with the
  setting removed. No Windows settings changed. The guide at `c48d067` covers
  installing a second copy and keeping shared data. The follow-up at `2996ef3`
  catches early deletion instructions. See `registry-c`, `path-a`, `guide-e`
  and `mixed-a` in scratch for the reviews, tests and named mutations.
- **WSL-verified** on the frozen trial of `2996ef3` over main `d0f286a` with 585 companion tests,
  zero skips and clean luacheck. Electron drew two fixture residents from
  `app.asar` using eight distinct local URLs. The Windows x64 archive passed the
  integrity, fuse and file-type checks. See `frozen-pre.*` and `final-pre.*` in
  scratch. **Stub-verified** with 1,253 Lua tests and 343 and 400 NO-VERDICT
  mob windows, zero mismatches. Catch still matches `7f9dbc9`.
- **Stub-verified** in a separate regression at `2996ef3` (`final-settings-red.log`).
  Changing Always on top after
  startup with invalid `settings.json` replaces the damaged file with defaults
  and that edit. The direction for startup is to keep the damaged file intact
  and apply edits only to the session until a successful restart. The prior
  regression for damage after a valid launch is a separate case.
- This trial is private and has no Windows desktop verification. After settings
  recovery, run both reviews on the complete branch, repeat suites, lint, replays,
  smoke and packaging, then merge and run the manual workflow on main. Verify the
  live catch and reload steps in `docs/release.md` before a beta tag.

## December 16–17 client evidence

- **Client-verified** on Forever 71427. Sessions 61–66 passed all eight login checks each,
  including both codec vectors. The timer marked Away at 300.022 and 300.008 seconds.
  All six saves use Pause the tank. None recorded Watch. P33 and P34 remain partial.
  Session 64 added 144 loot windows. Session 65 retained those windows and session 66
  added seven more. None of the 151 recorded a positive fishing flag or a catch verdict.
  All 57 AFK flags agreed with chat. The 27 new readings were all false.
  See `fixtures/captures/README.md` for the observed events and the open questions.
- **WSL-verified** with the Spyglass reader on six private saves in session scratch
  `live-1829`, `live-1953`, `live-2312` and `live-0125`. P36 passed for an empty tank.
  The sequence advanced from 1 to 6 and matched the saved counter each time. Keep the files private.
- **Stub-verified** replays of the saves from sessions 62–66 each returned 400 NO-VERDICT and no mismatches.

## Client gate 14

- **WSL-verified.** Both the pinned frozen review and Codex’s built-in review ran on the same
  branch and main commits. See `client-release/review-14.disposition` in session scratch for the
  findings and checks. The separate release keeps the pre-W1 loot-window analysis on main.
  The merge includes the reviewed README milestone. The installed addon matches main.
  Catch still matches `7f9dbc9`. Luacheck was clean on 60 files and the report tool.
  The trailer checks passed. The saved reports matched across 17,416 lines.
- **Stub-verified.** 1248 tests passed on the client branch and 1253 on the frozen merge
  and at deployment. 2 additional preflight tests checked AFK evidence and Watch exits.
  The two real mob captures replayed with 343 and 400 NO-VERDICT windows and zero mismatches.
  These are client-verified inputs. They do not establish fishing behavior.

## Continue the report on Lantern

The owner wants every reproduced case fixed test-first, with a split at the five-pass limit
and all checks retained. The report work continues on `side/w1-lantern`
in `~/projects/azeroth-aquarium-wt/lantern`. The client split has a common ancestor at `91e42ab`.
The worktree has its own older instructions. Use the rules in main. Ask before any unsettled
design decision and label the recommended option **(recommended)**.

Published on Lantern, separately from the installed client build

- `18f5546` shows disputed general events after the affected window when the item request
  search reaches its limit. It preserves the recorded time, item ID, quantity and secret markers.
  The report keeps the loot windows visible and omits the heading if no general rows are disputed.
  Stub-verified with 2,185 tests and 18 named mutations, including the sparse event summary.
- `fb40a41` checks for missing receipt copies using the latest possible channel start and read
  times. A later start can constrain the previous one through the intervening read. Stub-verified
  with 2,189 tests and 12 mutations. A read-only verifier checked 20 cases at the deadline.
  An earlier run failed the login timing check at 5.3 ms. The rerun passed the unchanged 5 ms limit.
- `e9adfe9` checks the order of the separate channels recorded after a close. A later
  handler can show that two consecutive channels could not both fit before a loot read.
  Stub-verified with 2,190 tests and eight mutations.
- `adcd81d` checks the time of a channel start against both logs. It checks saved channel
  ages against the clock spacing again when the repeat moves the earliest possible start.
  Stub-verified with 2,197 tests and 15 named mutations. The login CPU test took 6.4 ms
  during an earlier run under load. The committed revision passed the unchanged 5 ms limit.
- `df8df5b` adds the elapsed times of consecutive channels before checking whether the
  player could rejoin a loot window. Stub-verified with 2,212 tests and 29 named mutations.
- `953a02a` checks for a common start across repeated loot reads for channels started
  within the window. See `f3161f3` below for channels already active at opening.
  Adjacent identical constraints on the same channel share a retry. After 4,096 repeat
  checks, unresolved lists retain every row with “timing search limit reached”
  and omit scores and fishing conclusions. Stub-verified with 2,220 tests and 26 named
  mutations. All 7,560 simulated reports near millisecond boundaries kept their scores.
  The first stub test with 32 sessions of repeated reads
  exhausted the limit. The same input scored after the fix.
- `bd4a1bf` checks the order of adjacent readings. One subtraction cannot produce two
  different saved ages. A later close deadline can also force two reads onto the same instant.
  Stub-verified with 2,225 tests and ten named mutations.
- `52790b1` checks whether each earlier channel started within the window fits
  in the time left before the last rejoin.
  Identical reads on either side of a close share a timing check and keep the deadline.
  Stub-verified with 2,240 tests and 30 named mutations. The regression with 32 windows
  kept all 4,160 loot reads and scored after previously exhausting the retry limit.
- `1bffccf` detects when two distinct ages require readings closer together than the
  clock allows. The test now distinguishes a proven conflict from an unfinished search.
  Stub-verified with 2,247 tests and 18 named mutations.
- `a4f1670` checks whether the recorded starts and reads can occur in order for a single
  opening. Stub-verified with 2,258 tests and 31 named mutations. The separate check of
  15,246 simulated timelines retained every valid score.
- `bf5dec7` stops retrying a proven conflict when a later rejoin could not have changed it.
  A verifier reproduced the same-channel case with a read recorded as 2.000 seconds.
  Stub-verified with 2,258 tests and 12 named mutations.
- `f3161f3` checks the opening and later reads against the same channel start when
  the channel was already active. Stub-verified with 2,271 tests and 26 named mutations.
  All 10,290 valid timing controls retained their scores.
- `5ddf41c` carries the timing of a later close or rejoin back through earlier windows.
  The opening and rejoin may share a channel. Stub-verified with 2,277 tests and 33
  named mutations. The 48-event test retains every row when budgeting 47 more visits
  and scores at 48. The budget allows at least two full retries, including on the
  2,049-event fixture. The separate 400-window stress tests kept all the windows,
  scored the consistent recording and withheld scores for the contradictory recording.
- `0dee2a5` exercises the second retry. Stub-verified with 2,277 tests and 18 named mutations.
  The 2,049-event recording needs 4,098 additional visits after the first pass.
  With one fewer it retains the rows
  and withholds scores, pipeline totals and fishing conclusions.
- `96c5585` checks whether a later reading puts an earlier channel start or loot read
  past the receipt deadline in logins without a cast request in the windows.
  Stub-verified with 2,280 tests and 14 named mutations. A cast logged after both windows expired
  made no difference in the full-buffer test. At 2/8,192 seconds per channel a receipt
  could have been dropped. At 3/8,192 seconds the message was already too late.
- WSL-verified for these fifteen commits. The pinned reviews approved, lint was clean, all 17,416
  saved report lines matched, private scans found zero matches and GitHub matched each push.

The two published mob captures contain 2,268 channel ages including the general event copies.
A stub check of both endpoints matched the raw clock candidate for each field. Ordinary 16-digit
formatting alone missed 54 fields on December 7 and 51 on December 10. Those cases fit rounding
to 17 significant digits and then rounding a final 5 up to 16. That is evidence for reading
these files. Forever’s internal formatting process remains unverified.

Continue from the live branch head

1. Check the latest scratch notes in `continue-1215`, the branch head, cumulative diff and review verdict.
   Save the tree before editing. The December 16 interruption preserved the working files and the
   snapshot but truncated the running review and several scratch logs. Fresh checks replaced them.
2. The separate report commits have reached `75f95b2`. Check the live branch for newer work.
   - Use the December 17 evening queue first. Earlier evidence is in
     `session-1217/afternoon/gate/ledger`. The fifth timing review
     `channelspan.review.e` found five further cases. All reproduced in
     `dispatch-mc-check`. The two recovery commits above are already on the
     branch. Split the remaining changes into absolute timeout bounds and
     elapsed durations across starts. Check the late split, a hidden start
     between two requests, successive channels after close, a start after
     the last read and a source change without a close. Retain the owner's
     rule for disputed histories. In particular, verify the two-request
     interpretation before allowing any score on that evidence.
   - **Stub-verified** on disposable drafts only. `dispatch-nc` and `dispatch-nt`
     passed 1,123 focused cases. `window-nc` and `window-nt` passed 1,129.
     `prefix-nc` and `prefix-nt` passed 1,131. The corresponding `-ns.result`
     files record each run. Reconcile the metadata comment and clean up
     the five new test cases before splitting. These drafts have no approval
     or full gate. Keep the earlier snapshots below for comparison.
   - Save the diff in Lantern before editing. The combined `pairedrequest` draft
     split after its fifth review. Under `session-1217/afternoon/gate/ledger`,
     `window-fc` and `window-et` are the paired code and tests for pass D of
     `windowrequests`. The tests cover two hidden starts competing for one spare
     request, a request after expiry, the opening tied with a start, and event order
     at the receipt deadline. Pass C is archived in `window-ec` and `window-dt`.
     The pass E pair is `window-gc` and `window-gt`. The four pass D findings
     reproduced in stubs. The new cases check two durations in succession,
     a start retained by an expired window, two copies on the same clock
     and all 16 combinations of a full buffer and available requests.
     The four pass E findings reproduced in `window-it.red`. The timing
     change is now a separate slice called `channelspan`. In the ledger
     folder, `dispatch-mc` and `dispatch-mt` contain pass E. It passed
     2,298 stub tests and caught 27 named mutations. Lint was clean and the
     three capture reports were unchanged. `window-mc` and `window-mt` add
     the request count. `prefix-mc` and `prefix-mt` add general log requests.
     The last two combinations passed 1,124 and 1,126 focused stub tests.
     A rejoin with age 2 minus 1/2,048 seconds and a read aged 7 seconds
     cannot be five seconds apart. Use the corrected controls in these files.
     Rebase both after any timing change
     and repeat their own reviews and full suites. Check the positive
     control involving an earlier request, a start at 598 and a later start at 605.
     One spare may already have been used. Keep the 600-event eviction coverage.
     For upper bounds retain both `afternoon/eligibility/chain/end-code-e` and
     `afternoon/eligibility/chain/end-tests-e`, then rebase the drafts in `afternoon/bounds`.
     The original drafts remain intact. Do not publish the old combined diff.
   - The owner wants the evidence retained when a bounded timing search cannot settle
     a score. Show “timing search limit reached” and withhold scores and fishing conclusions.
     Repeat the 400-window measurements before the report merge gate.
   - The owner chose to withhold scores for an impossible opening age even if
     the channel has no further reads. Keep the evidence. See `inherited-0157`.
   - On December 17 the `copyrestart` draft reached five reviews. It split
     into `copyexcluded`, which checks when the recording rules out a new
     channel, and `copychoices`, which checks the remaining possible timings.
     See `postsent-0441` and `excluded-0519` in scratch. Keep one retry budget
     across logins and charge only the sessions that need another pass.
   - Two requests can precede one recorded channel start. The owner wants each
     request counted once. A spare can support a second start during a pause,
     including on a tied timestamp. Withhold scores when the histories disagree.
     The stub recorder copied the fish with 29 earlier receipts and lost it with
     30. See `excluded-0519/two` and `separate`.
   - The uncommitted third draft passed 2,284 stub tests and caught 22 named
     mutations before that finding. WSL checks found clean lint and all
     17,416 saved report lines unchanged. The combined rehearsal passed
     2,699 stub tests. Its two replays returned 343 and 400 NO-VERDICT
     windows with zero mismatches. This rehearsal is separate from the
     required report merge gate.
   Continue in the order recorded in `continue-1215` after `copydirect`.
   `singleage` (pushed), `channelspan`, request counts, general log prefixes, `windowbounds`, `copychoices`, `copyupper`, `copysnapshot`, `copyafter`, `copywithin`, `ageearly`, `agetime`,
   `agelink`, `ageoffset`, `agehold`,
   `agesent`, `keptchat`, `realign`, `closegap`, `replylog`, `loginspell`, `newlogin`, `gapmatch`,
   `aftercast`, `brokenfloor`, `filtertime`, `missingcast`, `channelproof`, `dispatchcopy`, `boundread`,
   `timeout`, `uncertain`, `located`, `suffix`, `agecopy`, `equalcopy`, `listed`, `stacksize`,
   `jointiming`, `backing`, `fork`, `spent`, `vanished`, `resume`, `clockorder`, `unexplained`,
   `crafttie`, `sibling`, `inherited`.
3. Use main's `tools/capped.sh` and `tools/codex-review.sh`. Test each finding, run named
   mutations, suite, lint, saved reports and read-only verifiers. Scan with main's
   `tools/private-scan.sh` from the worktree being pushed. Push each commit only after zero matches.
4. Before the report gate, integrate main without losing the report code, tests and decision in
   `docs/design/asap-plan.md` §2.6. The client split deliberately excluded the loot-window changes.
   Verify the combined tree, including the pending interruption marker in the addon, and repeat the
   full merge gate on a fresh frozen copy. Keep its logs separate from the client gate.
5. On December 17 I reused the scratch name `dispatch` and overwrote the original
   review transcript, mutation driver and check logs for `858d546`. No commit
   relied on the stale verdict. I recovered the patch and tree from Git.
   **Stub-verified.** A fresh review of that historical tree found two cases.
   Both reproduced there. Later commits `f2da864` and `cead973` already reject
   the impossible post-close and timeout readings respectively. Both regressions
   still passed at `8b3d0a7`. A second review of `cead973` found two more
   variants involving the next window. Both failed there. Only the timeout
   variant still failed at `8b3d0a7`. Pass E of `channelspan` passed all four
   local controls. Both historical reviews require follow-up. See
   `afternoon/gate/ledger/archive-dispatch/{README,CONTINUED}` and the
   `hist-six*` and `redo-*.out` files in the ledger folder. The W1 scratch
   folder has `dispatch-858d546.review` and `dispatch-recovery.review`.
   Keep this evidence separate from `channelspan`. The old gate script predates
   the client split. Refresh the commit list and recheck all four historical cases on the
   final tree before the report merge.

## Report decisions

Keep all surviving evidence visible. These decisions cover December 14–16.
When the request search runs out of steps, include the disputed general-log rows with their
recorded times and item details. Mark unrecorded times as unknown. Keep the other rows in the
event-name summary.

- Withhold the affected list’s scores and fishing conclusions for a missing required channel
  event, a discarded window that might have used the cast, or a catch that contradicts it.
  Mark interruptions on resume so they remain visible even when the general log rolls over.
- Count a late receipt once for its identifiable owner. Keep unlisted receipts as evidence only.
  The two saved mob reports should change only in those totals, from 29 and 57 to zero.
- If rounding makes two receipts indistinguishable from a single copied message, check the
  retained log. Withhold scores if the plausible interpretations disagree.
- Do not repair contradictory timestamps by guessing. After eviction, require independent
  evidence before inferring a second sequence. A delayed judgment’s time bounds events after
  its insertion in the same login. Earlier rows can have later times.

The owner settled seven further cases on December 15.

- A pause marker does not establish that the player cast again. Require independent
  evidence of a replacement before scoring. In two stub runs the recorder produced
  identical saves after a missing STOP was simulated in one of them. Only the other
  run included a replacement cast. See `pair-claim-logged` in scratch.
- Keep an expired window scored if the only gap is a later channel stop while
  capture was off. The saved cast can still acquire that stop.
- Save only the interruption flag on the affected window if the player logs out
  or reloads while capture is off. Leave missing events and receipts out of the save.
- Keep both observations when two eligible items disappear from one slot. Withhold
  the list’s scores if the interpretations would produce different results.
- Withhold the scores for any forced clock reversal in a recorded login. A delayed
  judgment bounds later events. Preserve independent evidence of duplicated sequences.
- Keep all rows and withhold scores when no recorded login or expiry can account
  for an extra handler missing from the active window.
- Keep scoring a replacement when the surviving events establish its position
  and the recorded times fit. An extra event still needs a separate explanation.

The owner also clarified these boundaries.

- Order alone can rule out a replacement. An untimed event before a matching read
  cannot occupy a position after it.
- Withhold scores when a silent pause could conceal a lost receipt. Older
  recordings can omit a Fishing cast while capture is off without a resume marker.
- Keep the rows and withhold scores when the channel ages contradict each other. A
  visible cast request alone cannot establish that a new channel started during a pause.
- Bound the search for possible item requests and withhold unresolved scores.
  The report allows 1,024 search steps per disputed window. It retains the
  loot-window evidence when that limit is reached.

Two read-only verifiers reproduced the wrong login on a repeated bag update and the missing
channel stop across a clock reset. The owner’s rule for ambiguous events at expiry still applies.
With only a matching contradictory pair and no evidence of a repeat, keep the rows and withhold
scores. A new login by itself is insufficient.

## Branch work

**WSL-verified** before editing. The original Lantern diff matched the inherited third cumulative diff (SHA-256 prefix `05ff32ff35e293a3`).
The archive, cumulative diffs, review logs, failing tests and mutation results are in
`~/.cache/azeroth-aquarium-scratch/session-1213/w1-01a271bf/`. The three slice commits use the original
reports' trailers. Their pinned approvals are in `01e.review`, `02d.review` and `03e.review`.

- `d51b5ee` restores the window after Watch, distinguishes client closes from Escape and handles overlapping
  movies and cinematics.
- `9e88176` wires Keep watch to presence and AFK, fixes the four takeover defects and records P35.
  The body, mode button, ordinary close button and resize grip count as clicks. Closing Watch during an AFK spell keeps it shut.
  The manual paths, Escape and deferred actions record errors and propagate them. The P35 test distinguishes
  screen dimensions from the view's dimensions.
- `9f5a3fd` writes AAQ 1 at logout and runs two login vectors. A failed vector or damaged catch list keeps
  the old line and sequence. The codec checks actual keys for arrays. Both saves stay read-only if either schema is newer.
  D53 and the schema comments are current.

The later commits address reproduced review findings. Their regression tests live with the changes.

- `6f34ca7`, `7f9b0ab` and `41dec47` protect damaged history and the previous export through
  repeated logins. A temporary capture still feeds live fish into the tank.
- `b233571`, `e2afef4`, `77783c7` and `91c85e1` fix P33 sampling, timing, sparse evidence and
  overdue closes. An unreadable transition gets one deadline check. Old timers cannot open a stale
  view or spin at fractional times. The report includes AFK evidence even with damaged catch records.
- `e5055fe` and `dc01b3f` keep the pre-Watch layout through frame failures and recheck combat at
  the end of loading. A plain lockdown reading can close Watch before the combat event. Login and
  `/aquarium capture` warn when new catches are session-only and export is paused.
- `26e0011` invalidates the old destination across a crossing, checks both blockers again before
  canceling a deferred close, separates a login combat sample from a combat event and repairs malformed
  settings on writable accounts.
- `2a23c5c` and `12c93f3` require combat clearance after login. A player flag change with a
  plain out-of-combat reading can resume an automatic opening blocked by a sample. A combat-start
  event still requires its matching end. If a manual opening beats the idle timer and the overdue
  sample detects combat, the tank immediately returns to its previous layout.
- `2e0afd1` confirms AFK before a queued automatic opening reaches the screen. A silent clear
  between world entry and the first frame ends the spell. A secret flag leaves the tank paused
  pending fresh confirmation.
- `91e42ab` retains an instance first confirmed on a later player flag and remembers sampled
  combat even if Blizzard closed the view first. It also fixes the two earlier follow-ups.
  Capture status counts sparse records by their positive integer keys. Both checklists now
  include the two P35 automatic trials and movement immediately before each `/afk`.
- `6d9464f` separates the client release from Lantern’s loot-window changes. It leaves every addon
  file, both checklists and the AFK report intact.

### Offline work on side/w1-lantern

- `42135e0` withholds scores when a recorded own-item loot event lacks its matching receipt.
  A later receipt in the tail of an earlier window is still valid.
- `ae710d8` checks inline and merged loot sources, including the old schema without merged tags.
- `0b3a41f` keeps a lost or redacted stack size from hiding a short catch. A missing or
  contradictory ID on a linked item also stops scoring. Money and empty slots keep their original scores.
- `2066e64` shows both conflicting currency IDs when the slot info and hyperlink disagree.
- `2a93c33` checks repeat reads, sources, window boundaries and event times.
- `e9991f4` checks the cast snapshot against SENT events and the channel parts already recorded.
- `bd266d0` bounds the expiry of each window by the clock reads in the recorded cast.
- `d93a753` checks the age of the most recent channel against the recorder clock.
- `eb7cd13` checks the last channel through subsequent openings.
- `fbc5d08` retains the earliest possible close across repeats and recording gaps.
- `4a75b7b` handles the recorder clock and the replay writer’s shorter numeric representation.
- `4d31895` checks repeat reads after close against the ages on the recorded channel.
- `c5d6233` bounds the next opening when a START intervenes.
- `d5cf323` checks elapsed time between openings across the two-second split boundary.
- `858d546` checks the previous deadline before a repeat or close changes it.
- `55ec0b6` reconciles receipts against active messages on both sides of a timeout gap.
- `3bb7861` checks the two-second join without rounding the limit first.
- `f2da864` checks elapsed time between dispatches and detects a malformed successor age.
- `d6db2b0` limits elapsed channel age through successive loot closes.
- `cead973` checks raw dispatch times across closes and channel changes.
- `aa2ee83` pairs reads with the surviving event log when the contents and sequence agree.
- `0bad12d` matches the surviving sequence and discards ambiguous timestamps on duplicated reads.
- `bd552fe` uses the paired samples for channel parts and the next dispatch.
- `042973c` checks close samples within a surviving read interval.
- `cbd22b0` matches a surviving close from the next read or the end of the active log.
- `a16a714` matches complete recorded intervals and ignores later closes after expiry.
- `5bca97e` checks event ordering before expiry, including rejoined reads and a surviving final event.
- `71f4634` prefers the full sequence when no independent evidence establishes another occurrence.
- `4a1895f` checks the retained Fishing SENT and STOP in chronological order.
- `c45c9ff` bounds the time of retained cast parts by immediately inserted verdicts.
- `1ff98d4` checks that a matched event precedes any immediate verdict following it.
- `2ef8c3c` checks the inherited cast sample against preceding judgments.
- `44dd99c` checks both window and general event timestamps on fallback.
- `1f87dcf` checks judgment times against events in matched loot windows.
- `1fc48c0` orders the first observed channel parts of a retained cast.
- `d91ee8f` uses surviving earlier events to rule out eviction of a recorded channel part.
- `25787fe` checks retained channel samples even when SENT has left the log.
- `47f1507` distinguishes an omitted cast from a misplaced cast.
- `14413d9` uses clock resets to identify logins.
- `6be1bf4` checks timing before accepting a duplicate interval.
- `0968520` counts the available logins before the first saved opening.
- `0575e62` checks resets after the last read.
- `505fc86` applies the last known time after an opening leaves the log.
- `478eac2` checks order after a surviving opening.
- `81e36c9` checks both clock intervals of the opening.
- `51f377b` checks gaps between repeated reads.
- `8cb2616` prevents one chat from supplying two receipts after the opening rolls out of the log.
- `f25bf56` checks messages against the active window and receipt deadlines.
- `b9bd292` checks for lost receipts when the buffer fills.
- `abdf524` tests how the recorder handles a replacement cast and item replies.
- `2e4c5f4` and `abe4179` check competing receipt histories when the buffer fills.
- `29f76f0` checks whether earlier loot reads could account for later item replies.
- `214c3ca` and `7c0edc9` bound the search and release memory between alternatives.
- `73e5c53` through `0f6f669` check which loot reads can request an item, how often a
  single Fishing cast could do so, and which alternatives count against the search limit.
- `faa9840`, `d1a0c10` and `7405374` use channel ages to bound the order of reads,
  recorded starts and timeouts.
- `9fe9943` checks the window clocks before checking copies of receipts. A later read
  can constrain when an earlier window closed. The precise five-second cutoff is still
  under review. The commits since `7c0edc9` changed the offline report and its tests only.

## Watch and saved history decisions

On main see `docs/design/asap-plan.md` §§2.3–2.4 and §2.9, and `docs/design/idle-progression.md` §2.1.

- Clicking the ordinary tank’s close button renews the five-minute presence window. Closing Watch while AFK leaves the tank paused.
- If the flag is secret at 300 seconds, use the last plain answer for pausing. Wait for plain AFK confirmation
  on a player flag change, combat end or world entry to open Watch. In trusted mode the deadline check does not repeat.
  Without any plain answer the fallback still samples at 300, 600 and 900 seconds.
- Pause cancels a pending automatic opening, even if the player switches back before the next frame.
  A Watch already on screen stays open.
- The second Alt-Z lets Blizzard close the restored tank along with other windows. After a cinematic, restore
  the pre-Watch tank and play only one close sound. An overlapping movie must finish first.
- The accepted W1 limit applies to outdoor loading screens, including boat and zeppelin crossings. The view
  closes and the tank stays paused. It can stay closed for the rest of that spell. Manual open, combat end
  and instance exit still have their usual effects.
- If a size or anchor restore fails, hide the tank and retry at the next open. Keep the saved geometry.
- Manual and automatic Watch both need a plain out-of-combat reading or `PLAYER_REGEN_ENABLED`
  after login or reload. A missing or secret combat reading gives no initial clearance.
- Keep a damaged catch list intact for recovery. Skip restoration and show new catches for this session only.
  Preserve the previous export and sequence. Use an identifiable record even when ancillary timing or event
  metadata is wrong. Otherwise require a known loot event and game time. Missing history is damage
  when a previous export or a positive sequence exists. A fresh install and an explicitly empty list remain valid.
  Keep zero and redacted item IDs with a valid loot event and time as evidence only. Reserve tank slots
  and the export for identifiable fish.

Keep surviving loot-window rows visible. Withhold scoring and fishing conclusions for a damaged
list, a secret item link or an unknown item quantity. See `asap-plan.md` §2.6 on Lantern.

## Earlier evidence and setup

- **WSL-verified** on CLI 0.177.4 and again after the update to 0.178.0. All nine full-access
  probes matched `docs/agents/codex.md`. The CLI diagnostic lists 12 base skills and 21 WoW skills.
  Starting a Windows process was **interop-observed**. Nested reviewers used bundled bubblewrap because it was absent from PATH.
  All 83 synthetic guard cases passed (**stub-verified**). The live hook trust check passed (**WSL-verified**). The owner waived the
  advisory WoW memory threshold for this run. The shared cap and one review alongside WoW stayed in place.
- **Stub-verified** on the three takeover commits with 967, 1,054 and 1,115
  tests. The 2026-12-16 checkpoint `9fe9943` passed 2,184 tests, with named one-line mutations
  in `closeorder-mut.log`. Read-only verifiers checked AFK,
  combat, frame errors, damaged saves, receipt attribution and clock timing.
- **WSL-verified** for `9fe9943`. Luacheck reported no warnings or errors in 60 files and the
  offline report. All three saved reports matched baseline. The trailer and zero-match privacy checks preceded each public push.
  Catch matches main and the merge base. Its last change was `7f9dbc9`.
- **WSL-verified** timing variability. The strict login CPU check recorded 5.0, 11.8 and 5.4 ms on
  separate development runs (limit under 5 ms). Each passed on rerun without changing the files.
  The 10,000-cross test took 1.013 s once against a 1 s limit. The 1,000-stream test took 0.392 s
  once against a 0.25 s limit. Both passed unchanged on rerun. See `report-verification.md` in scratch.
- **WSL-verified** at gate 13. The frozen review approved with a quantity issue. The built-in
  review raised additional offline evidence findings. See `branch-13.txt` and `builtin-13.txt`.
  The separate report branch still needs its full gate.
- **Stub-verified** at gate 13. Both mob captures replayed without mismatches, with 343 and 400
  NO-VERDICT windows. They give no evidence for fishing verdicts.
