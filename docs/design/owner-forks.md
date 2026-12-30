# Owner forks: round 1 (after research)

Date: 2026-12-01 · Status: decided (the owner's answers), plus Claude's defaults marked as such

Context: the research in `docs/research/` (index: `docs/research/README.md`) surfaced design forks
that only the owner can settle. Each was asked with a recommended option. The owner's choice is
quoted below, and the notes record what each choice implies for the design.

<a id="decided-tank-scope-2026-12-01"></a>
## Decided: one account-wide aquarium (2026-12-01)

Answer: "One account-wide aquarium". Every character's catches feed one shared tank, collection and
progression, and each character's own fishing still counts. Implication: the tank, the journal and the
progression live in account-wide SavedVariables (`AzerothAquariumDB`). Per-character data holds
only what is truly per character, such as window layout and that character's fishing skill reads.

<a id="decided-fish-care-2026-12-01"></a>
## Decided: owned fish never die; neglect makes them sulk (2026-12-01)

Answer: "Never die; neglect = sulk". This is Insaniquarium's Virtual Tank rule: hungry fish turn sad and stop
producing until fed, and nothing the player owns is ever lost. Both rival Forever addons have
permanent death; this is a deliberate difference.

<a id="decided-fish-look-2026-12-01"></a>
## Decided: hybrid look, 3D creature models plus exact item icons (2026-12-01)

Answer: "Hybrid 3D + icons". Fish swim as real WoW creature models: Forever has about 30 sea-life
models, so species share bodies, scaled or skinned per species. The exact item icon shows on
labels, the journal and toasts, and the icon is the fallback where no model fits. Condition: an
in-game performance check (N models vs frame rate) comes before building on it.

<a id="decided-away-2026-12-01"></a>
## Decided: rested bonus while away, no decay (2026-12-01)

Answer: "Rested bonus, no decay". **► Amended 2026-12-01 by `#decided-screensaver-idle-2026-12-01`: bounded idle progression via the screensaver is now allowed.** Nothing starves or decays while logged out. Returning players
get a capped "rested tank" bonus, modelled on WoW's rested XP.

<a id="decided-social-2026-12-01"></a>
## Decided: social features from the start (2026-12-01)

Answer: "Social from the start". Guild and party tank sharing or visiting, fishing derbies and
leaderboards are part of the first full version, not a later phase. Constraints from research:
- addon messages are throttled (prefix up to 16 characters, 255-byte messages, about 10 per prefix
  refilling at 1/s)
- Trial and Veteran accounts cannot send addon messages
- custom chat channels have been refused by the server (The Fishing Log had to move)
- rolled values are trust-based, so leaderboards must be labelled or designed to be verifiable

<a id="decided-catch-types-2026-12-01"></a>
## Decided: non-fish catches matter too (2026-12-01)

Answer: all three of "Junk becomes decor", "Coins/treasure collectibles" and "Trophy wall".
- Fished junk (old boots, waterlogged crates) becomes placeable decor.
- Fished coins (Forever's 44 Dalaran hero coins) and treasure become collections and treasure decor.
- Tournament or trophy fish and record weights get mounted on a trophy wall.

<a id="decided-beyond-fishing-2026-12-01"></a>
## Decided: other WoW activities feed the aquarium (2026-12-01)

Answer: all four of the options offered.
- **Cooking & inns:** cooking skill unlocks premium fish foods; resting in inns banks the rested-tank
  bonus; innkeepers share rumours of missing fish.
- **Exploring zones:** visiting zones unlocks themed tank biomes and decor.
- **Holidays & Extravaganza:** WoW holidays and the weekly Stranglethorn Fishing Extravaganza bring
  tank events, visitors and seasonal decor.
- **Quests, dungeons, rep:** real quests, dungeon clears and reputations unlock rare decor, visitors
  and themes.

Fishing stays the centre. These are inputs and unlocks, not replacements.

<a id="decided-breeding-2026-12-01"></a>
## Decided: full two-parent genetics (2026-12-01)

Answer: "Full genetics", with inherited traits and mutations, in the deep style of Fish Tycoon. The
owner chose it over the recommended one-heir model, knowing it is the larger scope.

## Defaults Claude set (unconfirmed; the owner may override)

These are **DEFAULT (unconfirmed)**. No `Decided:` trailer may point at them until the owner confirms.
1. **Randomness with pity, never gambling.** Rolls (rarity, variants, sizes, genetics) are fine and
   get bad-luck protection. No loot boxes or keys, no gambling trees, no real-money anything.
2. **Distinct from My Aquarium.** Don't reuse its framing: no "pearls" as the main currency, no
   catch "bucket", no dungeon "ornaments" naming. Use WoW-native terms instead.
3. **Food.** Basic food is free; premium foods come from tank currency and cooking unlocks. The
   addon never consumes, moves or deletes real WoW items.
4. **Seasonal content returns every year and carries no power.** Seasonal fish and decor are
   cosmetic or collection-only and are never missable.

---

# Owner forks: round 2 (after the GDD draft)

Date: 2026-12-01 · Status: decided (the owner's answers). Fork numbers refer to `docs/design/gdd.md`,
section "Round 2 forks for the owner". Every answer picked the recommended option.

<a id="decided-ground-rules-2026-12-01"></a>
## Decided: ground rules (forks 1, 2, 4; 2026-12-01)

Answer: "Confirm all three". DEFAULTs 1, 2 and 4 above are now **owner decisions**.
1. Rare rolls get visible bad-luck protection. Glimmer never buys better odds: no loot boxes, keys,
   gambling or real money (fork 1 A).
2. Stay clearly distinct from My Aquarium: no "pearls" currency, no catch "bucket", no "ornaments"
   naming; WoW-native terms (fork 2 A).
3. Seasonal fish (Raw Winter Squid, Raw Summer Bass) can live in the tank but have no production or
   power, and seasonal content returns yearly (fork 4 A).

<a id="decided-food-pantry-2026-12-01"></a>
## Decided: food and the two-key pantry (fork 3, first question; 2026-12-01)

Answer: "As designed". DEFAULT 3 is now an owner decision.
- Basic food is always free.
- Premium foods cost Glimmer and open by BOTH the real Cooking skill and the Keeper rank (GDD K53).
- Cooking a real dish is only observed, never consumed, and grants a free serving.
- The addon never consumes, moves or deletes real items.

<a id="decided-look-fallback-2026-12-01"></a>
## Decided: the look if the bench fails (fork 5; 2026-12-01)

Answer: "Focus 3D, then icons". Showcase fish stay 3D and ordinary fish become icons. The last resort
is an icon tank with "See in 3D" on each resident's card.

<a id="decided-social-fallback-2026-12-01"></a>
## Decided: social if the client blocks it (fork 9 A-C; 2026-12-01)

Answer: "Ship the fallback". If sending fails: watch-only plus plain-text tokens and export strings.
If receiving fails too: local boards and copyable brag text, labelled. If only whispers fail: visiting
and gene gifts wait, labelled. Full features arrive once a later probe passes.

<a id="decided-session-length-2026-12-01"></a>
## Decided: tuned for 2 hours a day (fork 6, first question; 2026-12-01)

Answer: "2 h a day". This is the economy's planning session length, so all one-time sinks take
roughly 1.5-3 months.

<a id="decided-orders-cadence-2026-12-01"></a>
## Decided: weekly orders plus one banked daily (fork 6, second question; 2026-12-01)

Answer: "Weekly + 1 banked daily". The daily banks up to 3 days.

<a id="decided-rested-spend-2026-12-01"></a>
## Decided: rested hours are spent only while fishing (fork 7; 2026-12-01)

Answer: "Only while fishing".

<a id="decided-keep-rule-2026-12-01"></a>
## Decided: the Keep rule, restocking and release (fork 10; 2026-12-01)

Answer: "As designed".
- The Keep rule decides at catch time and restocks ordinary repeats with a trip-summary line.
- Unhatched roe are restocked the same way.
- Release needs a confirmation and can be undone for 24 h.

## Still DEFAULT (Claude's recommendation; the owner may override)

**► Confirmed 2026-12-07 by `#decided-round2-confirmed-2026-12-07`** (round 3, Q6), aiming for full function.

These follow the GDD's recommended options until the owner says otherwise:
- Postcards only for zones with water (fork 3 E).
- Ship without innkeeper rumours, labelled, if P11 fails (fork 3 G).
- Test capacity is the owner plus one guildmate (fork 8 A).
- Leaderboards are guild boards plus a party board for a party derby (fork 9 D).
- Labelled fallbacks for holidays and reputation (fork 11 A).

<a id="decided-screensaver-idle-2026-12-01"></a>
## Decided: the screensaver contributes to progression, reasonably and never overwhelmingly (2026-12-01)

The owner, verbatim: "Consider designing the screensaver so that it contributes reasonably and meaningfully
to progression without overwhelming things (in insaniquarium, youd eventually earn so many shells as to
negate the progress of earning shells otherwise). Think of fun ways we could design idle progression with
this screensaver in general".

This **amends** `#decided-away-2026-12-01`, which said nothing runs offline and only a capped rested bonus
builds. Idle time spent watching the tank (the screensaver, and any equivalent in-game idle mode) may now
contribute to progression, under these constraints:
- **Meaningful but bounded.** Caps and diminishing returns keep idle progress well below active play, so it
  never negates the value of fishing (the Insaniquarium failure the owner named).
- **Fun, not farming.** Idle progress favours discovery, care and the tank coming alive over raw currency.
- **Still true:** owned fish never die, nothing decays, fishing stays central, no gambling, and seasonal content
  has no power.
The design is `docs/design/idle-progression.md`.

# Owner forks: round 3 (after the consolidation)

The owner answered `forks-round-3.md` on 2026-12-07. Verbatim: "1. Allow the option to pause or switch to a virtual
tank type mode (like the screensaver in insaniquarium). Ill let you work out the functionality/toggle kinks. 2. C. 3. B.
4 B. Also research how curator has their standalone client -- we may want to borrow/build on that type of
functionality. 5. A. 6. Go with recommendations lets try to build out full fiunctionality if possible. 7. A, making
sure we adhere to blizzard style UI (like curator to some extend and peggul does) 8. A. 9 A".

The owner did not veto any of the round's 57 "defaults you can veto", and later confirmed them
(`#decided-round3-defaults-2026-12-07`).

<a id="decided-afk-choice-2026-12-07"></a>
## Decided: AFK pauses the tank or turns it into a virtual tank, as the player chooses (Q1; 2026-12-07)

Answer: "Allow the option to pause or switch to a virtual tank type mode (like the screensaver in insaniquarium). Ill
let you work out the functionality/toggle kinks."
- AFK never runs the tank on the ordinary played clock, so AFK production is never uncapped (the problem Q1 named).
- The player chooses what AFK does:
  - pause the tank, as a logout does;
  - or switch to a virtual-tank mode, the in-game counterpart of the screensaver, which runs under the bounded idle
    rules (`#decided-screensaver-idle-2026-12-01`).
- Claude designs the toggle and its details: the default, how AFK is detected and left, what production, hunger,
  breeding and companions do in each mode, and the boards.
- Mechanics only from Insaniquarium, never its names or look (AGENTS.md).

<a id="decided-power-from-levels-2026-12-07"></a>
## Decided: Keeper levels hold all power; Feats hold looks (Q2 C; 2026-12-07)

Answer: "C".
- The croaker joins free at Keeper level 14. Talent points come only from levels (46 at the cap).
- The Heritage Reef, "Aquarist" and the top title stay on Feat points. The 19 point milestones are looks and titles.

<a id="decided-depths-after-v1-2026-12-07"></a>
## Decided: v1.0 as approved; the Depths come right after, as R9 (Q3 B; 2026-12-07)

Answer: "B". v1.0 stays R1-R7 (`brief.md#decided-gdd-plan-2026-12-01`), and all Depths work is R9.

<a id="decided-companion-order-2026-12-07"></a>
## Decided: addon work now, Windows work after v1.0, and a study of Curator's standalone client (Q4 B; 2026-12-07)

**► Amended 2026-12-07 by `#decided-asap-companion-2026-12-07`: Keep watch and the standalone client now ship as soon as possible.**

Answer: "B. Also research how curator has their standalone client -- we may want to borrow/build on that type of
functionality".
- The span probe runs on a free evening, and the in-game second screen comes right after R1. The Windows viewer, the
  screensaver and desktop 3D come after v1.0.
- Q4's three attached defaults stand as stated:
  - art from the WoW install stays off until the owner opts in;
  - prereleases ship unsigned, with a SignPath Foundation application;
  - the watch log comes with R10.
- Research Curator's standalone client, to borrow ideas from or build on, as its licence allows (AGENTS.md IP rule).

<a id="decided-played-hour-breeding-2026-12-07"></a>
## Decided: breeding counts played hours (Q5 A; 2026-12-07)

Answer: "A". Care, growth, parents' rest and the ray seer count played hours, at the GDD's planning rate of 2 played
hours per server day. The details are in `forks-round-3.md` Q5 A. Time in the virtual-tank mode counts only as
`#decided-afk-choice-2026-12-07` designs it.

<a id="decided-round2-confirmed-2026-12-07"></a>
## Decided: the five round-2 defaults are confirmed, aiming for full function (Q6; 2026-12-07)

Answer: "Go with recommendations lets try to build out full fiunctionality if possible".
- This confirms forks 3 E, 3 G, 8 A, 9 D and 11 A as "Still DEFAULT" above lists them.
- Full function means building each feature in full and making its probe pass: inn recognition (P11), the holiday
  read (P12) and the reputation read (P13). The labelled fallbacks ship only where a probe truly fails.

<a id="decided-ui-style-amendments-2026-12-07"></a>
## Decided: ui-style.md takes round 3's amendments, Blizzlike like Curator and Peg'gul (Q7 A; 2026-12-07)

Answer: "A, making sure we adhere to blizzard style UI (like curator to some extend and peggul does)".
- Amendments (a)-(e) of `forks-round-3.md` Q7 go into `ui-style.md`, the pinned tank's Escape exception included.
- It restates `brief.md#decided-blizzlike-ui-2026-12-01`: Peg'gul and, to an extent, Curator are the exemplars.

<a id="decided-glimmer-icon-2026-12-07"></a>
## Decided: Glimmer's icon is 132877, INV_Enchant_ShardGlimmeringSmall (Q8 A; 2026-12-07)

Answer: "A".

<a id="decided-top-title-2026-12-07"></a>
## Decided: the top title is "%s the Reefwarden" (Q9 A; 2026-12-07)

Answer: "A".

<a id="decided-round3-defaults-2026-12-07"></a>
## Decided: round 3's defaults are confirmed (2026-12-07)

**► Amended 2026-12-08 by `#decided-defaults-audit-2026-12-08`: the owner's card-by-card audit changes eleven of them.**

The owner, verbatim: "Defaults ok."
- This confirms all 57 "defaults you can veto" in `forks-round-3.md` (V1-V57; Q4's three are among them).
- It also confirms the AFK design's own defaults in `idle-progression.md` §2.1:
  - Pause is the default;
  - the Watch view has no rest-area gate;
  - the 5-real-minute presence rule and the 15-minute fallback;
  - one account-wide setting, not one per character;
  - no Keep watch at all if P33 fails.
- They are decided from today. Numbers stay tunable, as with every DEFAULT the owner confirms.

<a id="decided-asap-companion-2026-12-07"></a>
## Decided: Keep watch and the standalone client ship as soon as possible (2026-12-07)

The owner, verbatim: "I would prefer keep watch and the standalone client to be available ASAP".
- It amends `#decided-companion-order-2026-12-07`, which put the Windows work after v1.0. It also amends the idle
  design, which put Keep watch at R10.
- Both now come as early as possible, ahead of v1.0:
  - **Keep watch** (`#decided-afk-choice-2026-12-07`) may ship display-only first. Its bounded idle rewards follow
    when the idle sim exists.
  - **The standalone client** is the Windows companion: a viewer and a real screensaver, borrowing Curator-style
    ideas within its licence (`docs/research/curator-standalone-client.md`).
- The rest of the companion-order decision stands: the span probe, the in-game second screen, and Q4's three
  attached defaults. Art from the WoW install stays off until the owner opts in.
- Claude sequences these work items against R1 and the fishing capture, and cuts them into slices.

<a id="decided-defaults-audit-2026-12-08"></a>
## Decided: the owner's audit of round 3's defaults (2026-12-08)

The owner audited all 57 defaults, the AFK design's five and four open items on the audit page
(https://claude.ai/artifact/JmzijHNgPFMBDveNr4CQXM; the answers are in its `choices` store). He then confirmed Claude's
read-back with "OK". His comments are quoted verbatim.

- **Kept:** everything not listed below, including A1-A5 (the AFK design's five).
- **Vetoed** (the older plan returns, reworked where he asked):
  - **V30.** "Older plan sounds like it has some fun components. I think we should allow for bosses in tank to be
    something rare that can happen. I like visiting too. Gear as an outfit (such as weapons or certain pieces if designed
    well) sounds fun and funny. Come up with a "Best of both worlds" type plan".
  - **V36.** The addon reads the pet journal again, so water pets visit. They come as rows of V3's one visitor table,
    because the owner kept V3.
  - **V38.** The parked roadmap beyond the Shore returns:
    - four expansions, each with its own tank area, bloodline mark, unlocks and milestones;
    - the pirate cove set, the Hydraxian Waterlords visitor and the Mount Hyjal basket.
    Raid crowns stay out (V35, and the trade-dress rule).
  - **V39.** "Again, avoid simplifications and go for a "Best of both words" approach please".
  - **V40.** These return: the regalia ladder, the relic banner, the Spoils shelf, the for-show plaques, the gold
    Extravaganza plaque and the Master Angler header lettering.
  - **V45.** Tonight's dish returns.
- **Other:**
  - **V12.** "A changing store every day is not the same as a mobile game log in reward. This was in insaniquarium which
    predates mobile games and things were exciting looking at the store each day. Consider updating the plan".
    - The stall rotates daily again, with the Stallholder talent.
    - A shop whose stock changes daily is not, by itself, a mobile-game pattern.
  - **V25.** "l evel 50 with current plan is fine for now once people approach that we can design beyond". The curve and
    the cap of 50 stay. Level 50 is not "the end": content beyond it gets designed when players near it.
  - **V29.** "Current plan, but what fun bonuses can we design for guild/group (such as a "Fishing band" system) play?"
    Guild play still pays no XP. Claude designs fun group bonuses, such as a "Fishing band".
  - **V47.** "The offhand addon uses wow with a second screen for bags, character sheet etc. Besides that go with current
    plan. If it is more versatile to have the standalone client running while the game is running, go with that. Let me
    know what the best plan is". The owner accepted Claude's recommendation with his OK:
    - the in-game second screen (an Offhand-style span) stays the live second screen;
    - the standalone client may run alongside it, showing the last-saved tank, and it serves when WoW is closed.
  - **V48.** "Talk always animated forget about any frame rate considerations please". He confirmed it reads "Tank". The
    pinned tank stays fully animated, even in combat, with no frame-rate step-down.
- **Kept, with a note: V37.** "I like how they visit, but maybe we can plan a more expansive system for the beach later
  where we actually own things". Settlers keep visiting now, and a later beach system where you own things gets planned.
- **Approved** (open items the audit found):
  - **X1:** the Keeper's Path header band for the crest, the worn title and the Standard;
  - **X2:** the Codex cover slot;
  - **X3:** boss-style rings on Lunker and Legend cards and badges.

  X1-X3 amend `ui-style.md`.
  - **X4:** a "chamber-day" counts played hours.
- Claude designs the "best of both worlds" plans (V30, V39) and the Fishing band under
  `brief.md#decided-lean-clarified-2026-12-08`: keep the depth, and no look-alike systems.

<a id="decided-spyglass-controls-2026-12-18"></a>
## Spyglass account selection, window controls and file recovery (2026-12-18)

- **Newest save** follows the account that saved last. Picking an account pins it, even if its save disappears.
  Keep the option to return to **Newest save** visible for a lone pin. Remember the mode across launches.
- Without a tray icon, keep tank windows opened by the viewer or screensaver settings framed and
  focusable so the player can close them. The full-screen `/s` screensaver stays frameless.
  Explain that saved **Borderless** and
  **Do not take focus** choices apply on the next viewer launch with a tray. If settings are also
  read-only, show their values and disable those two controls. **Always on top** still applies.
- If an existing settings file disappears, becomes unreadable or uses a newer version, keep edits in
  memory for that session. Warn in Status and preserve any file that appears later. On a fresh install
  Spyglass can still create the file.
- An occupied settings lock may contain someone else's files. A process number alone cannot establish
  ownership. Leave ambiguous files alone, show the pending-save warning and retry. An empty lock
  directory can still be reclaimed after waiting. For a temporary file verified as ours, move it
  to a unique recovery name inside the lock and check again before deleting it. If the file changed
  during the move, preserve it under the recovery name, warn and retry.
  Apply the [verified handle rule](#decided-spyglass-cleanup-handle-2026-12-18) to final deletion.

<a id="decided-spyglass-installation-2026-12-18"></a>
## Spyglass screensaver installation and removal (2026-12-18)

- If two copies install or repair the same screensaver at once, keep the first verified
  installation. Ask the second copy to retry if needed.
- Keep a backup of the previous screensaver until the replacement passes verification.
  If verification fails, including when Spyglass cannot read the replacement, restore
  the backup only when Spyglass can prove the failed replacement is still its own.
  Otherwise keep the backup and warn in Status.
- If the Windows screensaver selection changes during removal or Spyglass cannot verify it,
  stop immediately. Leave the selection alone and show manual removal instructions in Status.

<a id="decided-spyglass-windows-selection-2026-12-18"></a>
## Windows controls the screensaver selection during removal (2026-12-18)

**Remove screensaver** never changes the Windows selection. A separate command to clear it
could erase a different choice made after Spyglass checked. This replaces the earlier
automatic clearing step in [the companion plan](asap-plan.md#35-modes-and-windows).

If Windows has this copy selected, leave its file in place. Status tells the player to
choose **(None)** or another screensaver in Windows, click **OK**, then retry removal in
Spyglass. Preserve the new choice. If the selection changes during removal or cannot be
verified, keep the files and show instructions. A player who is unsure which copy Windows
uses should leave the selection alone.

<a id="decided-spyglass-explorer-2026-12-18"></a>
## The player deletes the screensaver in File Explorer (2026-12-18)

DC1's **Remove screensaver** checks the selection and the local file. It never moves,
replaces or deletes a file. Another program could replace the file or its backup between
a check and a deletion by name. Keep the [Windows selection rule](#decided-spyglass-windows-selection-2026-12-18)
and retry the check in Status after switching in Windows.

If Windows is no longer using this copy and the checks agree, show the app folder and the
exact file name. Tell the player to quit all copies, close screensaver settings and delete
only this copy's `Azeroth Aquarium.scr` in File Explorer. If the file or selection changed,
or the player is unsure, leave everything in place and check again. If the file is already
absent, there is no local screensaver file to delete.

<a id="decided-spyglass-editor-2026-12-18"></a>
## Editing Spyglass settings outside the app (2026-12-18)

Keep publishing a complete settings file in one step. Tell players to quit Spyglass before
editing `settings.json`. If an external editor replaces or deletes the file between the final
read and the rename, Spyglass can overwrite the edit or recreate the file. The owner accepts
that narrow window. The [session protection rules](#decided-spyglass-controls-2026-12-18)
still apply to every problem Spyglass observes, even if a subsequent read would succeed.

<a id="decided-spyglass-original-3d-2026-12-18"></a>
## Keep aquarium customization across the two renderers (2026-12-18)

The owner chose a shared aquarium with original 3D art on the desktop. Keep Blizzard
models inside the WoW client. Spyglass can show the saved aquarium while WoW is closed.
Launching WoW or sitting at character selection is unnecessary. No game asset reader,
model extraction or copying from Curator is part of this work.

Keep species, body, size, traits, quality effects, swimming behaviour and decoration
placement consistent where the save provides them. Share the simulation and appearance
data. Keep the artwork separate so a future licensed source can use the same data.
Test the same saved fish in both desktop modes, visible 3D output, day and night
lighting and a return to 2D if 3D fails.

AAQ 1 currently supplies only item, quality and swim style per resident. Use the addon's
catalogue and visual rules for the rest. A preview may let the player try different
looks and move decorations. Keep those edits separate from catches until the export
can identify individual residents and carry their customization and layout.
[DC2](asap-plan.md) still follows the DC1 Windows report.

<a id="decided-spyglass-cleanup-handle-2026-12-18"></a>
## Require a verified Windows handle for recovery file deletion (2026-12-18)

A file can change at the recovery name between the last inspection and deletion.
For settings and last-good cache cleanup, verify the identity on the Windows handle
used to delete the file. If Spyglass cannot establish ownership or use that handle,
preserve the recovery file and warn. Never fall back to deleting it by path.
A retry of a completed save can retry cleanup only.

The [one-step save decision](#decided-spyglass-editor-2026-12-18) still covers
publication of settings. The player still handles [screensaver deletion in
Explorer](#decided-spyglass-explorer-2026-12-18).

<a id="decided-spyglass-windows-run-2026-12-25"></a>
## NTFS only, and a first run on Windows (2026-12-25)

Asked whether the screensaver may need an NTFS drive, the owner answered "sure if there arent any
practical limitations". A normal installation has none. The owner was told the three cases that do:
a USB stick or memory card, a folder that OneDrive keeps in sync, and a Windows Dev Drive. The
viewer works there, and the button says where to move the app. See the
[supported disks](asap-plan.md#supported-disks-2026-12-24).

The owner also allowed starting Spyglass on their PC for one guided test in its own folder. That
lifts the desktop hold for this test only. The owner does the clicks and chooses the screensaver.

<a id="decided-desktop-view-2026-12-25"></a>
## Looking at and controlling the owner's screen (2026-12-25)

During that run the owner wrote: "You have the permission to look at my screen like the swords and
sandals project does to answer your own questions about what is seen etc. You may even take control."

Use it for desktop checks the owner has allowed, with the owner at the PC. Capture and press only the
app under test and the Windows dialogs it opens. Say so before taking the mouse. Pictures stay in
private scratch, because Status shows the account folder. This does not lift the desktop hold.

<a id="decided-spyglass-moonbell-hd-2026-12-25"></a>
## Moonbell HD is the desktop tank's look (2026-12-25)

The owner wrote: "Let's proceed with the HD Moonbell art style -- this is a fine style until we have
something else". Moonbell HD is the reef, the twelve fish and the ornaments of the December 19 study,
all original work. It is the current choice, not a final one, so keep the art replaceable.

It applies to Spyglass, the viewer and the screensaver. In the game the
[Blizzard look](brief.md#decided-blizzlike-ui-2026-12-01) stays. The 2D tank remains: both show the
same saved fish, and 2D returns if 3D fails. DC1 finishes in 2D and Moonbell HD is the first part of DC2,
whose condition, a Windows report on DC1, is now
[partly met](../handoffs/2026-12-25-windows-run.md).

<a id="decided-overnight-build-2026-12-25"></a>
## Build ahead overnight, on branches (2026-12-25)

Asked whether the Windows test may be repeated after the fix, the owner wrote: "Yes. Please perform as
much testing and proceed with the updates as far as you can over night -- whther that is still working
on keep watch spy glass or living barrel or progressing onto the next sections like keeper's path,
guild waters, bodies, bloodlines, ecosystem, azeroth feeds, and paragons and seasons."

- **Building may start before a rung's client evidence.** This lifts the "evidence needed to start"
  column of [the readiness table](milestone-readiness.md#what-can-be-tested-when) for the builds made
  that night. They are stub-verified and stay on their own branches.
- **Nothing else moves.** No such branch is merged or deployed before its gate: the installed evidence
  build has to stay as it is for the first fishing session. Each rung's client-verified exit stands,
  and so do the reviews.
- **The design still decides.** A slice builds what a recorded decision or the design documents say.
  Where they leave a choice that is the owner's, build around it and ask.
- **Spyglass on the owner's PC:** the same test may be repeated once its fix is approved, in its own
  folder, with only Spyglass and the screensaver dialog controlled, one start by itself after the wait,
  and everything cleaned up afterwards. WoW must be closed.

<a id="decided-moonbell-run-2026-12-25"></a>
## Moonbell on the owner's PC, and the fishing skill (2026-12-25)

- **Moonbell may run on the owner's PC.** Asked whether Spyglass may be started there again to show
  Moonbell and measure its speed once the swimming fish are reviewed, the owner answered "Yes". The rules
  of the earlier runs hold: its own folder, only Spyglass and the screensaver dialog controlled, WoW
  closed, everything cleaned up. It lifts the desktop hold for that.
- **No fish was missed.** The owner has not fished yet: "skill rose from 1 to 4 from the legacy point talent
  that gives a free skill up ever 23 hours". So a rising Fishing rank does not prove a catch. Nothing may
  infer fishing, or pay for it, from the rank alone.
- **The owner bought more Codex credits**, so the pinned reviews go on as before.

<a id="decided-line-home-2026-12-25"></a>
## The Line Home, our own fishing screen (2026-12-25)

The owner had asked for "our own fishing UI during the fishing process that improves the default experience" and chose
from four options each time. The design is [fishing-moment.md](fishing-moment.md), with the research beside it.

- **1 B. Your Fishing key also reels in.** The promise "Passive, always" becomes: the addon never acts on its own. If the
  player allows it, their own Fishing key also reels in, through the game's Interact action, and a few of the game's
  settings, Auto Loot among them, change while they fish. They go back when the player stops, when a fight starts and at
  logout. It never casts for the player, and never uses, moves or deletes an item. The key does not ship if it cannot go
  back as a fight starts (P54).
- **2 B. Words, and the line in your small tank.** If catches an hour drop with it, the dark shape goes first, then the gathering.
- **3 B. One line for an ordinary catch, and the fish visits the tank.** The words can be switched off.
- **4 A. Its own small step right after Living Barrel,** the words first. The in-game second screen follows it, which changes
  [the earlier order](#decided-companion-order-2026-12-07). The five-line goal list of Keeper's Path opens only when pinned.

<a id="decided-spyglass-account-tank-2026-12-25"></a>
## Spyglass keeps the previous tank until a picked save can be read (2026-12-25)

When the player picks an account whose save was never readable, the previous tank stays on show, in the window and in the
screensaver, and Status names the account it came from. It is the same rule as for **Newest save**.

<a id="decided-spyglass-lock-2026-12-25"></a>
## Windows itself holds the Spyglass settings lock (2026-12-25)

One empty file, `settings.lock`, is opened alone while settings are saved. Windows frees it when the program ends, also
after a crash, and Spyglass deletes nothing. This replaces the lock folder, its leftover files and their verified deletion in
the decisions of [December 18](#decided-spyglass-controls-2026-12-18) and [its handle rule](#decided-spyglass-cleanup-handle-2026-12-18).
Files that are not ours are still never touched.

The owner allowed a short check first. **Measured on their PC** with small test files (Windows build 26300, Node v24.22.1): while
one program held the file another got `EBUSY`; killed by force, it left the file free at once, in 5 of 5 rounds. A file that its own
program holds open could be renamed over an older one, and it survived a rename that another program had blocked. A folder at the
name of the lock opens like a file there, so the program has to look first.

<a id="decided-small-answers-2026-12-25"></a>
## Full tank, damaged history and "Ask me" (2026-12-25)

- **Tank and Reserve are both full:** a fish worth keeping is let go, with a line of its own. There is still no waiting list.
- **Damaged catch history:** from Living Barrel on, new fish are saved, and only the export pauses. This replaces "for this
  session only" of December 13, which was about a tank rebuilt from that very list.
- **"Ask me" is dropped** as a Keep option. It needed a pop-up or a waiting list. How a player keeps the mark carriers that
  depths-and-shores.md left to "Ask me" is open until Bloodlines.

<a id="decided-moonbell-standard-2026-12-25"></a>
## Moonbell is the standard look (2026-12-25)

The owner: "moonbell is standard". Spyglass shows the Moonbell reef unless the player picks 2D, and it is no longer called a
preview. 2D stays as a choice, and as what a PC gets that cannot draw the reef or is too slow for it. It comes with DC2.

<a id="decided-both-monitors-2026-12-25"></a>
## One tank across both monitors, as an option (2026-12-25)

The owner: "could we give the option for the player to have the fish tank extend to both of their monitors if they want?"
The screensaver gets that choice beside the choice of one display. Until a player picks it, the tank stays on one display
and the others show the reef without fish.

<a id="decided-build-on-2026-12-26"></a>
## Go on building without the fishing session (2026-12-26)

The owner: "I will not be fishing yet. Write handoff to proceed with our next tasks (whether that is improving current systems
or moving onto new milestoens)".

- **Building ahead goes on,** for what exists and for new milestones. This extends [the overnight decision](#decided-overnight-build-2026-12-25)
  beyond that night, with the same limits: each rung stays on its own branch and is stub-verified, and nothing of it is merged or
  deployed before its gate. Living Barrel's gate is still a real fishing session on the installed recorder.
- **The order after Living Barrel** stays as decided: [the Line Home](#decided-line-home-2026-12-25) first, its words before the rest, then
  the in-game second screen. Keeper's Path follows. Its engines need nothing from the client, so they may be built beside them.
- **The reviews, the checks and the desktop rule stand.** A new test on the owner's PC needs a new yes.

<a id="decided-reef-run-2026-12-28"></a>
## One run of the finished reef on the owner's two screens (2026-12-28)

Asked whether the finished reef may run on both screens once WoW is closed and nobody is at the PC, for about ten minutes, the owner
answered "yes". It covers one run: the window, the reef on each screen, one tank across both in the reef and in 2D, and the start after
the waiting time. The rules of the [earlier runs](#decided-moonbell-run-2026-12-25) hold: its own folder, only Spyglass and the screensaver
dialog controlled, the screensaver settings put back, everything cleaned up. If it goes well, the branch is merged.

<a id="decided-wire-first-2026-12-29"></a>
## Keeper's Path before the second screen (2026-12-29)

The owner approved wiring Keeper's Path on its branch before building the in-game second screen.
This changes the [order of December 26](#decided-build-on-2026-12-26). All release and client gates
still apply. The second screen awaits a session in the client. The [one reef run](#decided-reef-run-2026-12-28)
stopped before any measurement. The owner will say “go” separately for another run.

<a id="decided-first-evening-2026-12-29"></a>
## The first evening in Living Barrel (2026-12-29)

The owner chose both recommendations from the first evening trials.

- **1D.** Each of the account's first 20 live fish earns 10 extra Keeper XP. Pay K102's 5 XP
  per new Fishing point above the account's best from Living Barrel onward, up to skill 300.
  Each character's first known rank sets a baseline and earns nothing. A skill gain by itself
  never creates a catch or spends a fish bonus.
- **2E.** Under the default Keep rule a first Runt, Slight or Sound still goes in the Codex and
  can fill an open tank slot. The grade alone no longer earns a Reserve place. First species,
  first sheens, Rare or better, first Hefty or larger grades and “Keep everything” still count.
  No eviction or waiting list. From Keeper level 5 the player can buy Reserve space in groups
  of ten at K24's prices, starting at 1,400 Glimmer.

<a id="decided-reef-retry-2026-12-30"></a>
## One more run of Moonbell on both displays (2026-12-30)

The owner said “You may also proceed work on the reef”. This clears one more run under
the [December 28 conditions](#decided-reef-run-2026-12-28). Wait for WoW to close, both
displays to be free and the unlocked PC to be idle. Restore the screensaver settings
and remove the test files afterwards. Check the pictures and measurements before merging.
Any further run needs its own approval. The in-game second screen still needs a separate
session with the owner.
