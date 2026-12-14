# W1 Keep watch takeover in progress

Codex (GPT-6), 2026-12-13 to 2026-12-14, session `01a271bf-7cc8-7163-a3a6-d98ae3751e28`.

## Start here

At this checkpoint GitHub has `f2da864` on `side/w1-lantern` in `~/projects/azeroth-aquarium-wt/lantern`.
The owner asked us to fix every reproduced case and repeat the full gate. The deployed build remains
`8b905a8`. W1 has no client verification. Wait for deployment before asking for a restart.

Read `STATE.md` and `docs/agents/map.md` on main. Consult the December 13 takeover for DC1,
the cards and the runner. Those trees are outside W1. Ask the owner before any unsettled design
decision. Explain why and put **(recommended)** beside the suggested option.

## Continue W1

1. Check both trees, the current branch head and the latest cumulative snapshot in session scratch.
   The next report slice at this checkpoint is `clockbound`. Compare any edits with its
   `-only.diff` and check the last verdict in its `.review` before continuing. Preserve changes
   before touching either file. The two files are `tests/test_evidence.lua` and `tools/capture-report.lua`.
2. Finish the offline report work. The slice order is raw dispatch times (`clockbound`), the
   read and close samples (`pair`), partial general log (`suffix`), receipt deadlines
   (`agecopy`, `equalcopy`), attribution (`scoring`, `backing`) and renamed cast fields (`outer`).
   The owner asked to split at the five-pass review limit and keep every gate. Reproduce each
   claim test-first. Run named mutations, tests, lint, saved reports, a fresh pinned review and
   write-nothing verifiers. Use main's `tools/capped.sh` for every suite, mutation, Node, Electron,
   packaging and heavy command. Before each push run main's `tools/private-scan.sh` from the
   worktree being pushed. For the W1 branch run it in Lantern. Push only on zero matches.
3. Resolve the four choices below. Repeat both reviews and the checks in `docs/agents/codex.md`.
   Use a new frozen copy of current main, verify the merge tree and compare Catch with both main
   and the branch point. Review logs through run 13 are in scratch. Check any scratch scripts
   against current heads first. Run 14 is next.
4. Merge with the reviewed README milestone (`progress.diff`), deploy from clean main, compare
   installed files, scan and push. Ask the owner for a full restart for the TOC additions.
   Update this handoff, the map and `STATE.md`. P33–P36 and fishing remain client checks.

## Four decisions still open

1. Turning capture off can let CastPart record a final channel STOP after the event log stops.
   Show rows and withhold scores for the gap **(recommended)**, or allow the unlogged part if
   capture remains off at the save. The off/on case is indistinguishable from a lost event.
   See `ca3red` and the capture-off tests in `tests/test_evidence.lua`.
2. Evicting the window that spent a cast can make a later chest look like a missed fish.
   Turning capture off during SENT can also leave a recorded catch that contradicts the window.
   Keep all rows and withhold scores for the affected list **(recommended)**, or withhold only
   the uncertain judgments. The two stub reproductions are in `gaps-history-tests` in session
   scratch. The first uses only window 1.4 of `fixtures/replay/auto-loot-on.lua`.
3. The December 7 client capture (`fixtures/captures/capture-20261207-161832-1.lua`) shows a
   receipt for item 1207 in 10.24 and 10.25. Only 10.25 logged its chat event. Neither listed
   the item. Keep it as evidence only and count late receipts only for identified windows
   **(recommended)**, or preserve that last count. The scratch report still counts it.
4. The stub recorder confirmed two fish 0.4 ms apart. The first arrived in the timeout
   gap at 224.9998 and the second at 225.0002 in the successor. Both receipts round to 225.
   The same saved rows fit a single copied receipt and can produce a false UNBACKED score.
   Keep the rows and withhold scores when feasible interpretations disagree **(recommended)**,
   or prefer the interpretation that backs more units. See `ro5ambiguous` and `ro5red2`.
   In scratch the general event log resolves the intact trace. For the remaining failure, copy the
   test in `ro5ambiguous` and set `cap(env).events = {}` before calling Report.lines. See
   `period-knownring` and `period-withoutring` for the two checks.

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

## Watch and saved history decisions

On the W1 branch see `docs/design/asap-plan.md` §§2.3–2.4 and §2.9, and `docs/design/idle-progression.md` §2.1.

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
list, a secret item link or an unknown item quantity. See `asap-plan.md` §2.6 on the branch.

## Evidence

- **WSL-verified** on CLI 0.177.4. The full-access probe matched `docs/agents/codex.md`. All nine checks passed.
  Starting a Windows process was **interop-observed**. Nested reviewers used bundled bubblewrap because it was absent from PATH.
  All 83 synthetic guard cases passed (**stub-verified**). The live hook trust check passed (**WSL-verified**). The owner waived the
  advisory WoW memory threshold for this run. The shared cap and one review alongside WoW stayed in place.
- **Stub-verified** on the three takeover commits with 967, 1,054 and 1,115
  tests. The latest reviewed slice `f2da864` passed 1,733 tests, with named one-line mutations
  in `elapsed-mut.log`. Read-only verifiers checked AFK,
  combat, frame errors, damaged saves, receipt attribution and clock timing.
- **WSL-verified** for `f2da864`. Luacheck reported no warnings or errors in 60 files and the
  offline report. All three saved reports matched baseline. The trailer and zero-match privacy checks preceded each public push.
  Catch matches main and the merge base. Its last change was `7f9dbc9`.
- **WSL-verified** at gate 13. The frozen review approved with a quantity issue. The built-in
  review raised additional offline evidence findings. See `branch-13.txt` and `builtin-13.txt`.
  The later fixes still need the full gate.
- **Stub-verified** at gate 13. Both mob captures replayed without mismatches, with 343 and 400
  NO-VERDICT windows. They give no evidence for fishing verdicts.
