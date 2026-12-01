# Checker verdict: `docs/design/desktop-companion.md`

Write-nothing checker `check:companion` of workflow `wf_31ef91ee-083` (2026-12-01), copied verbatim from the run's journal. These are claims for the consolidation pass to confirm or reject. They have not been re-verified, and line numbers refer to the draft as committed.

## Verdict

FAIL. The claim does not fully hold: 2 firm findings (clauses 2 and 3) and 3 uncertain ones (clauses 1 and 4, plus one citation tag). Per clause:

(1) No memory reading, automation or Blizzard-art redistribution: HOLDS for memory, automation and art; injection is UNCERTAIN.
- Memory: barred at L217 and L344; WoW is detected by image name only.
- Automation: no keys and no companion /reload (L156, L344). CVars and the HUD are left to the player or Offhand (L70, L106). Sync is the player's own secure click (L155).
- Art: releases ship route A only, and route C stays local and outside the repo (L214, L227-228). C3 checks that no Blizzard file is in the zip or the repo (L287).
- Injection is uncertain because C4 generates an addon inside the game folder (see violations).

(2) Freshness: MOSTLY HOLDS. L82-83 and L153-156 match CDC:7-8, 265-270 and 309 (saves only at logout, /reload, quit or disconnect; refresh about 2 s after a save). L43 overgeneralizes.

(3) Buildable from this WSL machine: FAILS as worded at L205-206, which overstate what was built. The substance matches ST:18, 185 and 239-240 (C++ webview/webview host, llvm-mingw cross-build, PUC 5.1 WASM). Only the Lua core was actually run in WSL.

(4) No owner-decision contradiction; offline Glimmer only as a fork: HOLDS.
- Offline Glimmer appears only as Fork 4 C (L375) and the idle design's fork 1 C (L335). The defaults are view-only and 0 Glimmer (L88, L318, L327).
- It respects decided-tank-scope (L325), fish-look and look-fallback (L321, Fork 2 A), blizzlike-ui (L322), lean-progression (L323), public-repo and release-pipeline (L324), and the screensaver-idle amendment (L36-41, L318). It adds no decided- anchors.
- Nit: L337 calls the Insaniquarium form "uncapped", but L330-331 cite its hidden per-session cap (VT:276).
- Uncertain: its evidence-tier names against AGENTS.md:23-27 (see violations).

(5) Option-1 recommendation is LIVE: HOLDS. Fork 1 A (L356) is the in-game span. The code path exists: Main.lua:72-76 adds the catch to the tank on CATCH_CONFIRMED, Adapters/Catch.lua:3,305 emits that on the player's own loot receipt, and TankWindow.lua:195 redraws every frame. It depends on the S0 probe and is honestly labelled not client-verified (L73).

(6) Forks are the last heading: HOLDS. "## Forks for the owner" at L353 is the last heading and runs to the end of the file (L385).

Citation spot-checks (22 checked, 20 hold, 2 fail):
- Hold: L53 Main.lua:72; L63 PROBE:41-42,55-56 (the 854/226/586/360 px arithmetic also checks); L68 OH/README.md:60; L83 CDC:7-8; L115 OH/README.md:147; L119 TW:145; L120 TW:21,138; L121 TW:36-43,132; L123 TW:197 and GDD:652; L153 CDC:309; L158 ST:12,147-155; L161 STATE.md:34; L198 ST:185; L217 CA:89,165,229; L297 ST:47; L318 IDLE:41,52,215 and IJ:92-94; L319 IDLE:151,360, IJ:60 and TS:79; L330 VT:274,276; L334-335 NW:320 and IDLE:403-407; L343 CDC:170.
- Fail: L205 ST:239 (overstated); L345 CA:8 (tagged V where the source is V/I).

Outside the claim:
- Fork 1's letters do not match the §3.1 table: in the table C is CreateWindow, in Fork 1 C is the external window.
- Fork 1 offers no CreateWindow option, although L131 makes it the preferred design if /etrace works.
- The export payload at L146-147 leaves out the rested pool, yet L320 says the companion may estimate it (CDC:251 includes it).

No file was written.

## Violations

1. **Line 43; 82**: [Clause 2, freshness; FIRM] L43 says 'No file the client writes is live (CDC:7-8)'. CDC:7-8 covers only SavedVariables. CDC:11 says only that 'No other channel is known to be live', and CDC:12, 122 and 319 say the chat log's flush timing is unknown and still needs a probe. The doc's own route F at L191 says 'Flush unknown (CDC:122)', so L43 contradicts it. L82 ('The client writes its files only at logout, /reload, quit or disconnect, never on a timer') has the same problem if 'its' means the client's files: CDC:85 and 94 record Blizzard's glue SavedVariables written separately (12 s after the burst, and at 12:48:18 on entering the world). The timing claim for the addon's own SavedVariables is correct.

2. **Line 205**: [Clause 3, buildability; FIRM] L205 says 'The page and Lua already run and test in WSL under Node (ST:239)', but no page exists. ST:7: 'No Windows binary was built here; the Lua part was run here'. ST:181: 'Nothing in this table was built'. ST:218: '(INFERRED; nothing built)'. Only the Lua harness ran, in WASM VMs under Node: the 16 pure files, the test vectors and the 900-step Tank run. ST:239 lists the page as something buildable today, not as already running. Fix: say the Lua core runs in WSL under Node and the page is not built yet.

3. **Line 206**: [Clause 3, buildability; FIRM, lower severity] L206 says 'The host cross-builds with a user-local llvm-mingw and the 9.8 MB WebView2 package (ST:240)', as if the build were established. ST:240 marks only the sizes and the CI runner image as verified; whether the build works is inferred ('V sizes and image / I fit'). The research also needs a third user-local download, the webview/webview source (ST:18, ST:240). cmake is absent, so the build needs a plain compiler command or a user-local cmake that was never checked. The research infers that the host can be built in WSL but does not show it; the doc should say so.

4. **Line 289-300; 372**: [Clause 1, 'injects into the game'; UNCERTAIN] C4 is part of the recommended end state (Fork 4 A, L372). In it the companion creates and keeps rewriting an addon inside the game's install: Interface/AddOns/AzerothAquarium_Watch/, a TOC plus Ledger.lua. Ledger.lua is executable Lua ('AzerothAquariumWatchLedger = {...}', CDC:281) that the client loads and runs at the next login, and its rows feed progression. CA:42 reads the no-memory, no-injection, no-automation rule as 'The companion reads files only, and never touches Wow.exe'. L327 itself says only that C1-C3 write nothing into a WoW folder. The ToS row at L344 covers memory, keys and process detection only. It does not weigh this write path against the other half of the same EULA clause, which bars software that 'changes and/or facilitates the gameplay or other functionality' (CDC:171). In C4's favour: this is the WeakAuras Companion, WowUp and Curator Feed.lua pattern (CDC:152-154, 162-166, 281), the client's own addon loader runs the file, and nothing enters the running process. Dismiss this if 'inject' means injecting into the running process only.

5. **Line 239; 265; 274; 284**: [Clause 4, AGENTS.md rules; UNCERTAIN] L239 says 'Each exit names its evidence tier (AGENTS.md:23-27)', but the C1, C2 and C3 exits use 'headless in WSL' and 'desktop-verified'. AGENTS.md:23-27 defines neither. It defines only stub-verified and client-verified, and says nothing is 'working' until it is client-verified. ST:243 called the same on-PC checks 'client-verified by his report'. Either define the new tier and what it proves, or map these exits onto the AGENTS.md tiers.

6. **Line 345**: [Citation spot-check; UNCERTAIN, tag only] L345 tags 'Route C meets the EULA's text (CA:8)' as V. CA:8 is tagged V/I, and CA:59 labels the reading of the EULA 'Reading (I)'. The doc's own L219 tags the same point 'V quotes / I reading'. This breaks the doc's own rule at L15: 'A research file's own tag is carried over unchanged'.
