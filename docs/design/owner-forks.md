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
