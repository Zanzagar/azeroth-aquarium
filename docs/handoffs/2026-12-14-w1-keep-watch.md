# W1 Keep watch takeover in progress

Codex (GPT-6), 2026-12-13 to 2026-12-16, session `01a271bf-7cc8-7163-a3a6-d98ae3751e28`.

## Start here

At this checkpoint GitHub has `9fe9943` on `side/w1-lantern` in `~/projects/azeroth-aquarium-wt/lantern`.
The owner asked us to fix every reproduced case and repeat the full gate. The deployed build remains
`8b905a8`. W1 has no client verification. Wait for deployment before asking for a restart.

Read `STATE.md` and `docs/agents/map.md` on main. Consult the December 13 takeover for DC1,
the cards and the runner. Those trees are outside W1. Ask the owner before any unsettled design
decision. Explain why and put **(recommended)** beside the suggested option.

## Continue W1

1. Check both trees, the current branch head and the latest cumulative snapshot in session scratch.
   Compare edits with the slice’s `-only.diff` and check the last verdict in its `.review`
   before continuing. Preserve changes before editing `tests/test_evidence.lua` and
   `tools/capture-report.lua`. Read the newest notes in `continue-1215` in session scratch.
2. Finish the offline report work. Follow this order in scratch.
   `closeelapsed`, `ageearly`, `agetime`, `agelink`, `ageoffset`, `agehold`, `agesent`,
   `keptchat`, `realign`, `closegap`, `replylog`,
   `loginspell`, `newlogin`, `gapmatch`, `aftercast`,
   `brokenfloor`, `filtertime`, `missingcast`, `channelproof`, `dispatchcopy`, `boundread`,
   `timeout`, `uncertain`, `located`, `suffix`, `agecopy`, `equalcopy`, `listed`, `stacksize`,
   `jointiming`, `backing`, `fork`, `spent`, `vanished`, `resume`, `clockorder`, `unexplained`,
   `crafttie`, `sibling`, `inherited`.
   The rebased `gapmatch` tests include the replacement decision below. Use the
   current scratch files and check the parent before applying them.
   Check each base and test first.
   The owner asked to split at the five-pass review limit and keep every gate. Reproduce each
   claim test-first. Run named mutations, tests, lint, saved reports, a fresh pinned review and
   write-nothing verifiers. Use main's `tools/capped.sh` for every suite, mutation, Node, Electron,
   packaging and heavy command. Before each push run main's `tools/private-scan.sh` from the
   worktree being pushed. For the W1 branch run it in Lantern. Push only on zero matches.
3. After the report work, repeat both reviews and the checks in `docs/agents/codex.md`.
   Use a new frozen copy of current main, verify the merge tree and compare Catch with both main
   and the branch point. Review logs through run 13 are in scratch. Check any scratch scripts
   against current heads first. Run 14 is next. Check the built-in review’s exit status
   and read its findings even if the frozen review approved. In scratch, `check-disposition`
   verifies the two commits and both review logs against the reviewer exit record. Record
   the evidence for each disposition before clearing a merge.
4. Merge with the reviewed README milestone (`landing-progress.diff`), deploy from clean main, compare
   installed files, scan and push. Ask the owner for a full restart for the TOC additions.
   Update this handoff, the map and `STATE.md`. P33–P36 and fishing remain client checks.

## Report decisions

Keep all surviving evidence visible. These decisions cover December 14–16.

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

The owner also clarified three boundaries.

- Order alone can rule out a replacement. An untimed event before a matching read
  cannot occupy a position after it.
- Withhold scores when a silent pause could conceal a lost receipt. Older
  recordings can omit a Fishing cast while capture is off without a resume marker.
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
  The later fixes still need the full gate.
- **Stub-verified** at gate 13. Both mob captures replayed without mismatches, with 343 and 400
  NO-VERDICT windows. They give no evidence for fishing verdicts.
