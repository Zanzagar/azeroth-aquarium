# The Line Home: the minutes at the water
Date: 2026-12-25 · Status: **decided** on 2026-12-25: 1 B, 2 B, 3 B and 4 A of section 13 ([the owner's answers](owner-forks.md#decided-line-home-2026-12-25)). Step 1 is built on a branch and only stub-verified ([section 15](#15-step-1-as-built)). Nothing here has been seen in the client. A critic re-read the sources the same day; the corrections are in the text.

The owner asked for "our own fishing UI during the fishing process that improves the default experience". This joins two concepts, "The Quiet Line" and "The Line Home", into one proposal. The research is in `docs/research/fishing-ui-addons.md` (short: RES).

**Tags.** "You" is the player, "the owner" decides. [V] read in code, client data or a project document. [L] a store page or comment. [I] inference. Untagged lines are design. (T) marks a number to tune. **Paths.** `D/` = `docs/design/`, `NOW/` = Blizzard's interface source, build 1.60.1.71619 (path in RES).

## 1. The proposal in short

Three parts, each worth having alone. Together they join the lake and the tank.

1. **The words.** One small row above Blizzard's cast bar says what your next press does, then what you caught and where it went.
2. **The hands.** The key you already cast with also reels in. No aiming, no new key to choose. **We never cast**; your own button does.
3. **The picture.** The line you cast into the lake also hangs in your own tank. Your fish come up and swim along under it, and the catch comes home into the same water.

**Words in the middle, picture at the side.** Three rules hold it together: everything shown is true; nothing of ours moves suddenly or sounds from cast to loot; everything borrowed goes back.

**Why us, in a field of 513 fishing addons.** At least 27 of them already cast and reel with one key, and none of those keeps the fish. Two tank addons do keep the fish you catch, My Aquarium and Vibe, and Vibe even flies the catch from a drawn bobber into its tank. In both, a neglected fish dies, and nothing in the tank answers to the line in the lake (RES §2, §8). Ours joins the two. And our tank needs the mouse just when default fishing ties it to the bobber: a mote clicked in flight pays half more (`D/gdd.md:216` V). So the key is not a side feature; it lets the game be played as designed.

**What no addon can do:** notice the bite. No event names it (RES §4). We never blink, count down or say "now".

## 2. Your first five minutes

*Elwynn, a pole in your hand, Fishing on key 3. The times are only an example: nobody has measured fishing here yet.*

**0:00.** You stop at the lake. A small row fades in above the place of your cast bar: **[3] Cast**. Under it: "A fish you have not met lives here."

**0:05.** You press 3. The line flies. The row shows a mouse with its right button lit: "Right-click the bobber at the splash". Nothing has been borrowed yet; this is the game as it is. Splash. You click the bobber, then the fish in the loot window.

**0:35. Your first fish.** The row shows its icon: "Raw Brilliant Smallfish. Sound · In the tank". Above it, one toast: New species. High on the screen, the banner for Keeper 2. When all of that has faded, one small panel asks its only question, with four ticks: my 3 key also reels in; fish go straight to my bags; music steps back; show my tank beside me. You press **Turn on**.

**1:10.** You press 3. Now your tank opens, small, to the right of your character. A bobber drops onto its water too, with a line up to the corner. The fish you just caught comes up and swims along beneath it. You still watch the lake. Splash. You press 3 again: no aiming, no window. In the tank the line lifts out, and a second fish drops in where the bobber was.

**2:00.** Behind the glass passes one dark shape, a bigger fish of the same kind. The row had said it: "One at Hefty or better: second star".

**2:20.** You press too soon. "That was early. Wait for the splash." No sound, no count. You cast again.

**3:10.** A wolf bites you. Row and small tank are gone at once, and 3 is your plain Fishing button again. You win. They come back.

**4:20.** This one is Hefty. The dark shape turns, rounds the edge of the glass, gains its colours and joins the others. "Hefty · In the tank · Second star", and the banner for Keeper 3. Three in ten catches are that big (`D/gdd.md:192` V), so today you were a little lucky.

**5:00.** You put the pole away. The music comes back. "This trip: 3 home, +199 Glimmer". The small tank closes.

You read no manual, chose no key and aimed at nothing. And every fish you caught is still swimming.

## 3. The screen

```
            ┌─────── toast, special catches only ──────┐
            └──────────────────────────────────────────┘
                                                             ┌──────── Brookwater ───────[□][X]┐
               ┌────┐ ┌──────────────────────────┐           │                             ╲   │
               │  3 │ │ Reel in at the splash    │           │~~~~~~~~~~~(o)~~~~~~~~~~~~~~~~~~~│
               └────┘ └──────────────────────────┘           │         ><>  ><>                │
                       ▐███████████░░░░░░░▌                  │      ><>              ▒▒▒▒<     │
                        Blizzard's cast bar                  │  ><> (low, pale: hungry)        │
                         [ action bars ]                     └─────────────────────────────────┘
```

| Piece | Size and place | Made from |
|---|---|---|
| **The row** | 248 x 32, centred 8 above Blizzard's cast bar (208 x 11). Its spot is read once a line has been out for a second, and counts from the next time the row fades in (before that, and without that bar: 240 above the bottom centre, T). It can be moved while Blizzard's Edit Mode is open: there it shows an example to drag, and a right-click takes it back to this spot. Clicks pass through, except on that example and on the closing line of a trip | our own frame on `UIParent`, strata MEDIUM; fades in 0.2 s |
| Key cap | 32 x 28 at the left, wider to the left for a long name; black key name | `KeyBindingTemplate`, 40 x 35 at scale 0.8 [V `NOW/Blizzard_SharedXML/Mainline/SharedUIPanelTemplates.xml:2292`] |
| Mouse picture, same place | 21 x 28 | atlas `newplayertutorial-icon-mouse-leftbutton` or `-rightbutton`, 52 x 69 [V client table] |
| Words | 208 x 28, text 8 from its left edge. One line: `GameFontHighlightLarge`. Two lines: `GameFontNormal` over `GameFontHighlightSmall` | atlas `ui-castingbar-textbox`, the plate under Blizzard's own bar [V `CastingBarFrame.xml:198`] |
| Fish icon | 28 x 28 with its quality border, inside the plate at its left; the words then start right of it. The cap's place stays free for the cap | `D/ui-style.md` row 32 |
| **The small tank** | 320 x 220: title band 24, water 305 x 192. Bottom left corner 150 right of and 130 above the screen's bottom centre (T). Movable, and remembered apart from the big window. If you close it, it stays closed for that trip | **the compact mode as confirmed**, title band and water only (`D/ui-style.md:404`): `ButtonFrameTemplate` without portrait, attic and button bar |
| Its surface | 18 below the water's top edge | the tank's own tint, with a 1-unit light edge |
| Its bobber | 24 x 24 | the game's model 201000; until that is seen working, atlas `Cursor_Fishing_32` at 20 x 20 [V they exist] |
| Its line | 1.5 thick, white at half strength, from the water's top right corner to the bobber | `CreateLine` |
| The toast | Living Barrel's own, its lower edge 12 above the row, but never below its own 250. At 250 too when you have moved the row or switched it off, or when no toast fits above it | `D/ui-style.md` row 18 |

If the big or pinned tank is already open, the line hangs there and no small one opens. **One rule to learn: a key cap means that key works now; a row without a cap means it is resting, or that we do not know your key.** Shape says it, not colour.

## 4. Every state

"3" stands for your own key. The last column applies only after your yes.

| State | The row | The small tank | The key |
|---|---|---|---|
| **No pole in hand** | nothing | closed, unless you opened it yourself | your own |
| **At the water, no line** | **[3] Cast**. Under it, once per stay, what this water still has for you. Gone after 10 s | if open: fish swim as always | casts, by your own button |
| Fishing is on no bar | "Fishing is in your Professions window" / "Press K and drag it to your bar", with your real key. Never shown beside another fishing addon, whose users need no button on a bar | - | untouched |
| **Casting**, until the bobber has lain 1.0 s (T) | "Casting", no cap | the bobber drops at the left (x 24) with one still ring; the line follows | rests, so a double press cannot throw the line away |
| **Waiting** | **[3] Reel in at the splash**. Without our key: the cap of the game's own Interact Key if you switched that on and bound it; otherwise the mouse picture, "Right-click the bobber at the splash". Beside another fishing addon: the words alone, because we do not know its key. With the sound off: "... when the bobber dips" | the bobber drifts evenly to the right (x 24 to 281 in 30 s). **The line's length is the time left.** Your fish gather under it | the game's Interact |
| **Waiting, but the game's target is not the bobber** (you turned away, or an NPC or enemy is targeted) | no cap. "Turn to the bobber", or the mouse picture | as above | rests: no recast, nobody spoken to, nobody attacked |
| **Bite** | **no change: we cannot know** | **no change** | Interact |
| **Reeled in**, until the loot closes | the words stay, no cap. Without a loot for 2 s at most (T) | the line lifts out in 0.3 s; the fish wait below | rests, so no cast lands on the loot. With no loot window open the rest ends after 4 s (T), because the closing event may go missing (`docs/client-checklist.md`, step 2) |
| **Ordinary catch**, about 96 of 100 | icon, name in its quality colour, "Sound · Restocked, +4 Glimmer" or "Hefty · In the tank". 3 s, or until the next line is out | the fish drops in where the bobber was. Kept: it stays. Restocked: it crosses once with its own kind behind it (about 6 s, T) and leaves at the back | casts again at once |
| **Special catch**: new species, new star, Rare or better, Lunker | the same, with the word: "Rare · Colossal · In the tank". The toast where Living Barrel plans one | all fish turn to the newcomer and follow it across once. If the dark shape stood for it, the shape comes in (section 5) | casts again at once |
| **Too early** | "That was early. Wait for the splash." 3 s | the fish drift apart | casts |
| **Got away** | "It got away." The first time on a trip also: "More fishing skill helps." | the fish drift apart | casts |
| **Ran out** | back to **[3] Cast** | the line comes up empty | casts |
| **Broken off:** you jumped, moved, cast something else, opened a mob's or a chest's loot, or died | back to **[3] Cast**. No cap while you cast that other spell; nothing while you run, ride, swim, are in the air or dead. Never "Reel in": that bobber is gone | the line comes up empty | your own |
| **A fight** | gone at once | the small tank fades in 0.2 s; a tank you opened stays, without the line | your own again, before the fight locks the keys |
| **Done** | "This trip: 4 home, 14 restocked, +68 Glimmer". 4 s; a click opens the trip summary | the trip's newcomers cross the front once; it closes if it opened by itself | your own |

- **A trip** is Living Barrel's "while fishing": it ends 5 played minutes after the last cast or catch (K46, `D/gdd.md:225` V), or when the pole leaves the hand, on mounting or at a loading screen.
- **Sound.** None of ours from cast to loot: a splash in the tank could be taken for the bite. The game's own reel-in sound marks the catch. A toast that falls due while the next line is out appears silently.
- **The next cast never waits** for a fish, a toast or a line of text. Everything is granted before anything moves. (On disk it is only after a logout or `/reload`, like all saved data.)
- **Nothing arrives while a line is out.** If you cast again before the last fish has dropped in, it is simply there, swimming. A drop, a turn or a shape rounding the glass during the wait could be taken for the bite.
- **Words** stay plain: no praise, no "almost", no count of misses, no bad-luck number (those stay in tooltips, `D/brief.md:126-127` V).

## 5. What the picture means

| You see | It means |
|---|---|
| **Fish gather under the bobber:** none at first, all fed ones after five recent catches | Kinship, a real bonus: each catch lifts what the whole tank makes by 3 % for 30 minutes, up to 15 % (K10, `D/gdd.md:189` V). With n catches (0 to 5) and m fed fish, n x m / 5 come, rounded up |
| **Who swims closest** | the kind you caught last, which earns up to 25 % more |
| **A fish stays low and pale** | it is hungry |
| **On your first cast at a water, some fish come first** | they were caught here (every fish keeps its place of origin) |
| **One dark shape, far at the back** | what this water has and your tank lacks: a species you have not met, or one big enough for the second star. No shape: this page has nothing left to ask |

- The fish stay at least 20 below the bobber and never touch it. A nibble would be a lie.
- The shape passes on every third cast of a stay (T). It moves against the bobber's drift, so nobody takes it for a fish on its way to the hook. It says nothing about chance.
- **When it is caught:** it turns, rounds the edge of the glass, gains its colours and slows among the others, all within 1.5 s.
- **A limit to be honest about.** In Living Barrel the fish are round item icons. A darkened icon is a dark disc, not a fish. So the shape needs one 3D body lit almost black, to be looked at first (P64). If it fails, the row's second line carries the wish alone until Bodies brings 3D fish.
- Hovering over the water says all of this in words, plus rested hours and what the next star needs.

## 6. One question, once

> **While you fish**
> ☑ My **3** key also reels in
> ☑ Fish go straight to my bags
> ☑ Music steps back
> ☑ Show my tank beside me
> *Everything goes back when you stop.*   [ Turn on ]  [ No thanks ]

- It comes after the first catch, when its line and toast have faded, through Living Barrel's polite popup queue. Never at login, never while a line is out, never over a game window. It comes **once**. Casting puts it away for good, and the closing line of that trip then says where the choices are. Nothing asks again: the owner ruled out "pop-up offers" (`D/brief.md:111-112` V).
- A flat panel (`DefaultPanelFlatTemplate`, 300 x 190, `UICheckButtonTemplate`) above the row. It shows only the lines whose part is installed. If the game is muted, the third line becomes "Mark the bobber for me". If Fishing has no key, or a gamepad is in use, the first line is missing.
- The same choices stand under Options > AddOns, plus: show the row; ignore a second press for 0.5 to 3.0 s. The row is moved, and put back, in Blizzard's Edit Mode (section 3), which the tooltip says. The options page also says: "No addon can tell when a fish bites. This one does not either." One button there puts the game's settings back, for the day something went wrong (section 7, rule 3).
- **Mark the bobber** (off unless chosen): a still 48 x 48 fishing cursor over the real bobber. It shows where to look, not when to press.

## 7. What is borrowed, and how it goes back

| Borrowed | From, to | Until |
|---|---|---|
| Your Fishing key | your button, resting, the game's Interact, resting, your button | the loot closes |
| `SoftTargetInteract` (the game's own "Enable Interact Key") | 1 to 3 | the loot closes |
| `SoftTargetInteractArc`, `...Range` | **only if P53 shows they are needed** (RES §3) | the loot closes |
| `autoLootDefault` (the game's own Auto Loot) | 0 to 1. The game also has a switch that is not a saved setting, `C_AutoLoot.SetUseAutoLootToggle`; if it works for us (P60), nothing is borrowed here | the loot closes |
| Music and ambience | a quarter of your own level | 60 s after the last line, or the pole comes off |
| `SoftTargetNameplateInteract` | 0 to 1, for the marker only | the loot closes |

1. Quieter, never louder. Master and Sound Effects volume are never touched. Neither are camera, gear, chat or the rest of the interface.
2. **All of it goes back as a fight starts**, when the pole comes off, at `/reload` and at logout. For the key there are two ways, and we use both: we clear it when the fight's first event arrives, and a secure state driver on `[combat]` clears it without us. Five Forever addons ship such a driver (RES §3 V). If the driver cannot be set up, no key is borrowed.
3. **A crash is the hard case, and none of the addons read here has solved it.** The game writes our saved file only at logout, `/reload`, quit and disconnect (`docs/research/companion-data-channel.md:8` V/L). A note made during the session dies with it. Schmendrick's code says the same of its own repair (`CVarGuard.lua:12-13` V). So:
   - First choice: the client's temporary settings (P60). If they vanish with the client, there is nothing to repair.
   - Otherwise we note your own values at every login, before we borrow anything, so they are on disk from the first normal logout on. At a later login, a setting that still holds exactly what we borrow, against the note, goes back to the note, and one line in chat says so. The note is shared by the account, because volume is not saved per character.
   - **What stays open:** a crash in the very first session, before any note is on disk. There the button in the options puts back the game's defaults. The borrowed key itself is never at risk: such bindings are not saved.
4. A value you change meanwhile is yours. A value already right is not borrowed.
5. The key never changes while it is held down; only a starting fight overrides that. It reels only while the game's target is the bobber (object 35591). It rests while an NPC or an enemy is your target, because the game's Interact action can also talk to or attack that one (`NOW/Blizzard_GamepadTargeting/Bindings.xml:7` V).
6. While the line is out we look every 2 s whether the game still shows it. If not, everything goes back, even when the closing event never came.
7. **Another fishing addon is loaded: we borrow nothing and do not ask.** Nobody can list 513 addons, so there are three tests: the well-known names; a key that somebody else already overrides; a setting that somebody changes back. Row and tank still work, because they only listen.
8. Gamepad: Blizzard's own button already reels, so we borrow no key and no targeting.
9. The key is free for everybody. It is never a talent and never sold.

**Other awkward moments.** *Bags full:* the game's own words, "Inventory is full." (`ERR_INV_FULL`), and "Make room, then take the fish"; the key rests while that window is open, and we never hide it, because hiding it ends the loot [V]. *Swimming, mounted, running:* row hidden, Blizzard's own message stands. *Instances:* hidden, like the goal list. *A water without a page:* no shape and no second line, everything else works.

## 8. What we borrow and what is ours

No code, art or words of any addon are used. (An earlier draft said "Nothing on the line yet"; that is Improved Forever's own sentence, so it is out.)

| Idea | From | Licence | How we use it |
|---|---|---|---|
| Name the next press | Angleur; Fishing Companion | all rights reserved | our row, with Blizzard's key cap |
| One key becomes the game's Interact | nearly all; the action is Blizzard's | - | on the key you already have |
| The key rests over loot, never changes while held | Angleur | all rights reserved | same rule, own code |
| Music at a share of the player's own level | WoW Fish Counter | MIT | same share, per trip. It also raises Sound Effects to full; we do not |
| Old values on disk, repaired at login | Fishing Buddy; WoW Fish Counter; others | all rights reserved; MIT | rule 3 above, noted at login instead of at the cast, because theirs does not survive a hard crash either |
| Time told by the line; two misses told apart | Improved Forever: Fishing | MIT | the bobber drifts home; plain words |
| A marker on the bobber | Fishing Alert; OneCast | MIT; GPL-3.0 | optional and still |
| The catch travels from the bobber into a tank and stays | Vibe | none | our own fish; it drops in where the line hung |
| What you have not caught is a dark shape | Improved Forever: Fishing | MIT | one shape, behind the glass, that later comes in |
| Agree who does what | The Fishing Log with FishFry; Hooked by cdaz with Better Fishing | all rights reserved; none in the zip | rule 7 above, for every fishing addon we can notice |

**Ours:** the line in the tank itself. Your own fish under it, there for a reason the save can prove. A catch that is still swimming tomorrow and cannot die. One wish behind the glass instead of a checklist. The key you already use. Silence.

**Where the two concepts disagreed**

| Point | Chosen | Why |
|---|---|---|
| Captions: in the tank or in the row | the row | one place to read, near the lake. The compact tank stays exactly as the owner confirmed it |
| Ask about the key, or about the tank | one panel, four ticks | two questions in five minutes are one too many |
| A drawn scene pulls the eye from the lake | keep it, slow and silent | it is what makes this ours. Catches an hour, with and without it, decide |
| Goals in the row | one line, once per stay, between casts | useful before a cast, noise during one |
| Buttons in the small tank | none | [□] opens the big one; from Keeper's Path the turtle does the feeding |

## 9. What changes in existing decisions

**One thing the owner confirmed would change:** when the goal list shows (ui-style row 35, question 4). **Three more decided things are touched,** and the owner was told so: the promise in the plan he approved, what a restocked fish says, and what comes right after Living Barrel. Items stay untouched (`D/owner-forks.md:114`), bad-luck meters stay on hover, rested hours are spent only while fishing. These texts need the owner's yes or an edit:

| Text | Change |
|---|---|
| `D/gdd.md:93,95` "Passive, always", "never casts, loots, uses ..." | Claude's words, never put to the owner as a question, but part of the plan he approved (`D/brief.md#decided-gdd-plan-2026-12-01`). The README lines they cite are gone. New words with a real anchor: question 1. They drop "never loots", because we would switch the game's own Auto Loot on |
| `D/owner-forks.md:149` (decided): repeats are restocked "with a trip-summary line"; `D/brief.md:113-114`: "one trip summary" | the summary stays; the row adds a line per fish: question 3 |
| `D/owner-forks.md#decided-companion-order-2026-12-07`: the in-game second screen comes "right after R1" | two things now want that place: question 4 |
| `D/keepers-path.md:37,277` "No pop-up windows", "No window opens by itself" | one exception, once in a lifetime: the panel of section 6. The small tank opens only after its tick |
| `D/ui-style.md:452` "Anything that takes the keyboard" | one exception: the player's own Fishing key, one line at a time, never in a fight, only after a yes |
| `D/ui-style.md:434` an ordinary catch is "a splash" and a summary line | adds the row's line and the visit: question 3 |
| `D/ui-style.md` §2 | new rows for the fishing row, the line in the tank and the bobber marker: no row covers them today, and the guide binds every frame |
| `D/ui-style.md:502` animations last at most 1.5 s | write down that swimming fish are scene, not interface animation |
| K110 and ui-style row 35, the five-line goal list "while fishing" | shown only when pinned: question 4 |
| `D/gdd.md:637` the tank opens small at the first cast "if the player allowed it" | built at last. No part of Living Barrel's plan does it today |
| `docs/research/fishing-log-addon.md:465` | volume and the reeling key reopen; lures and outfits stay "Avoid" |
| `README.md:178`, `docs/client-checklist.md:3`, `D/feats.md:49` | reworded in the same commit as the build that borrows a key |

## 10. Build steps

Living Barrel keeps its plan and its exit. Each part has its own files (a pure state machine in `Sim`, one listening adapter, one adapter that alone may borrow keys and settings, two UI files). It touches Living Barrel in two places only: one more field in the view (Kinship) and the toast's height, which that plan already marks as tunable.

| Step | Holds | When | Done when |
|---|---|---|---|
| **0. Listen first** | nothing installed. **The game's sound must be on.** After the planned checklist, ten more casts with the game's own Interact Key and its sound cue on, by ear (P55); then the options go back as they were | the first fishing session | the owner says what was heard; the recorder gives the cast's identity, both misses and the time from cast to loot |
| **1. The words** (FM1) | the row, borrowing nothing: next press, catch line, misses, trip end. Works beside any fishing addon | right after Living Barrel's exit, before or after the second screen (question 4). A branch may start earlier if the owner allows it, and only while no Living Barrel part or review is waiting for the machine | 20 fish, each with one true line, with and without another fishing addon |
| **2. The hands** (FM2) | the panel, the reeling key, no loot window, softer music, the marker, the repair at login | after step 1 and question 1; first a small test build for P53, P54, P60, P61, P63 | 20 fish on one key; a fight, a `/reload`, a logout and a client closed by force in mid-line leave every key and setting as before |
| **3. The picture** (FM3) | the line in the small tank, gathering, visits, who came from here, the shape if P64 passes | after step 1, beside step 2: different files, neither waits for the other | the owner fishes 15 minutes with it and 15 without: no fewer catches, and wants it back |
| **4. In Keeper's Path** | goals move into the row and the tank's tooltip; lure time left (reading only); what a get-away counts for | with that milestone | the list appears only when pinned |
| **5. Later** | 3D fish under the line (Bodies); rumours and Legends give the shape a story (Azeroth Feeds); Gill sits on the rim and holds the line (`D/depths-and-shores.md:146` V) | with those milestones | their own exits |

- **Pace.** If a catch comes twice as fast as planned, the first upgrade arrives at 14 minutes instead of 20. Three times as fast leaves only about 2 hours of room in the economy (`D/gdd.md:379,399` V). So the catch log notes how each fish was reeled in, and catches an hour are measured both ways before any retuning.
- **Saved data.** The choices, the small tank's place and the borrowed values need a schema step with a migration and a test.
- The pinned second-screen tank also has its turn right after Living Barrel (`D/asap-plan.md` §1). Which goes first is part of question 4. The line hangs in it too.

## 11. Probes

P51 is the last number in `D/gdd.md` §11. Both concepts used P60; the look probe is therefore P64. P56 and P59 (pools, lures) are not needed here.

| # | Question | How | Needed by |
|---|---|---|---|
| P1, P14 | the loot window; the two misses | the planned fishing session | step 1 |
| P52 | is the Fishing cast's own ID and time readable? | the same session; the recorder logs it already | step 1 |
| P55 | does the game's "Interact Key Sound Cue" sound **at the bite**? Which slider does the splash follow? | sound on, then three clicks (Interact Key on, bound, cue on), ten casts, by ear. If yes, it joins the panel and is the only true bite cue anyone could offer | step 0, step 2 |
| P53 | does the Interact key reach the bobber with the stock range and direction? Is it the bobber and not an NPC? | ten casts each way, one beside an NPC, one with an NPC targeted | step 2 |
| P54 | can keys and settings go back at the moment a fight starts? Test the event and the secure driver apart | a borrowed key, a low-level mob. In 156 recorded fights the warning came first [V], and OneCast and Angleur hand back at that moment [V code] | step 2: **the key does not ship if both ways fail.** If only the settings fail, they go back when the fight ends and the texts say so |
| P60 | may an addon use the client's temporary settings for the ones in section 7, and what is left of a borrowed setting after a crash and after a lost connection? | three Forever addons already call them for other settings [V code]. One setting each way; `/reload` first, then close the client by force in mid-line and log in again | step 2: **needed**, because the promise "goes back" hangs on it |
| P61 | how soon can a fish bite, so that a 1.0 s rest never costs one? | first estimate from the recorder | step 2 |
| P62 | does the borrowed key work with the interface hidden (Alt-Z)? | one cast | step 2, optional |
| P63 | is the key found when Fishing sits on another addon's bar or in a macro? | two set-ups | step 2; otherwise the player picks a reeling key in the options |
| P57, P58 | casting while mounted; gamepad | three casts; a pad | step 2, if in scope |
| P64 | do the bobber model, the dark shape and the default place look right at this size? | draw them once, the owner looks | step 3 |

## 12. What we leave out, and why

| Left out | Why |
|---|---|
| A bite alert, a countdown, a "bite likely" bar | the first is impossible; the others draw the eye from the lake, and nobody knows how Forever spreads its bites |
| A cast button, a new cast key, double right-click | the player has a cast button already. The double click fights with the camera |
| Lure button, pole and gear swap | real items: the owner decided against that. Swapped weapons are also a frequent complaint on Forever [L] |
| A louder splash | the longest-running complaint, and the slider lifts every other effect too |
| Hiding the interface, moving the camera | flashing screens are a complaint; the style guide bans camera moves |
| Timing scores, combos, streaks, a game during the wait | nothing can measure them, and the owner ruled out engagement bait |
| A card or toast for every fish | four of five would be Common |
| The missing fish's name | the innkeeper's rumour will tell it |
| Anything outside the game: the Windows app listening for the splash or sending a key | that is what the automation rules describe [I] |

## 13. Questions for the owner

**1. The promise "Passive, always": what may the addon do with a key press of yours while you fish?**
It says the addon "never casts, loots, uses, moves or deletes". That was Claude's wording, taken from a line about the test recorder. You approved the plan it stands in, but were never asked about it. What you did decide by itself is that the addon never consumes, moves or deletes real items.

| Option | Gives | Costs |
|---|---|---|
| A. Only watch, as written | nothing to explain or give back. Words and picture still come. We show where the game's own Interact Key and Auto Loot are | you set up a second key yourself and must face the bobber |
| **B. Your own Fishing key also reels in** (recommended) | one key, no aiming, no set-up; the mouse is free for the tank; still no cast of ours | one exception to the keyboard rule and five probes. It fails if keys cannot go back as a fight starts. A crash may leave a setting changed until the next login |
| C. A key of ours casts and reels | works even when Fishing is on no bar | the addon now casts. One more key to choose, and the same feature as at least 27 others |
| D. The full kit: C plus lure and pole | what the big ones offer | undoes your decision on real items, and brings their worst complaints |

*Recommendation: B.* New words: "The addon never acts on its own. If you allow it, your own Fishing key also reels in, through the game's Interact action, and a few of the game's settings, Auto Loot among them, change while you fish. They go back when you stop, when a fight starts and when you log out. It never casts for you, and it never uses, moves or deletes an item." So "never loots" goes: the game would loot for you, by its own option. The leftover risk: Blizzard has never ruled on one-key fishing in writing that we could find, and its licence also forbids, in wide words, unapproved software that "facilitates the gameplay" (RES §9). If both ways of P54 fail, it becomes A. If your bars hide the key from us, you pick a reeling key once.

**2. How much of the tank should be on screen while you fish?**

| Option | Gives | Costs |
|---|---|---|
| A. Words only | the calmest screen; the tank opens when you open it | the wait stays empty, and we look like the others |
| **B. Words, and the line in your small tank** (recommended) | the wait belongs to your fish; it asks once and remembers | a second thing to look at. Guard: slow, silent, measured, one click to close |
| C. Your fish around the real bobber in the lake | the eye never leaves the water | needs two of the game's display settings, leans on a name plate others fight over, and the tank itself stays away |
| D. As planned today | no new work | about 96 of 100 catches show nothing unless a window is open |

*Recommendation: B.* If your catches an hour drop with it, the dark shape goes first, then the gathering.

**3. What should an ordinary catch say?** About 96 of 100 are Common or Uncommon.

| Option | Gives | Costs |
|---|---|---|
| A. Nothing; the trip summary lists it | today's plan, the leanest | silence at the best moment |
| **B. One line in the row, and the fish visits the tank** (recommended) | every fish is met once, without a pop-up, a sound or a click | a line per fish, near your rule against notification spam. It replaces itself in one place |
| C. Only the visit, no words | the quietest picture | you must open a card to learn its size |
| D. A card for each fish | the most drama | noise after ten minutes |

*Recommendation: B,* with a switch for the words.

**4. When, and what becomes of the five-line goal list planned for Keeper's Path?** That list would show at the same time.

| Option | Gives | Costs |
|---|---|---|
| **A. Its own small step right after Living Barrel; the list then opens only when pinned** (recommended) | Living Barrel is not delayed; one place to read, not two | changes a style rule you confirmed (row 35). Keeper's Path starts a little later. You also gave the in-game second screen that place |
| B. Inside Living Barrel | the first playable already feels like this | it delays the first playable and blurs its proof that each fish counts exactly once |
| C. Together with Keeper's Path | built once, with goals from the start | a whole milestone of silent fishing |
| D. The words with Living Barrel, the rest later | fish speak from day one | one more part in a build that must stay simple to prove |

*Recommendation: A,* with the words (step 1) first and the second screen next, because the line hangs in that tank too. And permission to build it ahead on a branch, unmerged, whenever Living Barrel leaves the machine and the reviews free. Your overnight permission covered only the builds of that night.

## 14. What could go wrong, and what we do not know

- **It pulls the eye from the lake,** or becomes wallpaper. The 15-minute comparison in step 3 decides, not taste.
- **The first catch is crowded:** a line, a toast, a banner and then the panel. They come one after another; if it still feels like too much, the panel waits for the second catch.
- **"Restocked" may confuse:** the real fish is in the bag while the tank's one swims off. The tooltip explains it once.
- **The default place** may cover action bars or the bobber on some screens. P64 looks at it on the owner's.
- **Not known:** whether a fishing line reads as we expect; whether the borrowed key reaches the bobber; how soon a bite can come; how model 201000 and the dark shape look at this size; what a crash leaves behind. No fishing session has been recorded yet.

## 15. Step 1 as built

Written December 27, 2026, with the fixes of December 28. **All of it is stub-verified, on the branch `rung/line-home`, not merged and not deployed.** Nobody has seen the row, and no fishing has been recorded. So the exit of section 10 ("20 fish, each with one true line, with and without another fishing addon") is met on the simulated client only. What the real one must show is in `docs/client-checklist.md`, "Line Home trial".

| File in `AzerothAquarium/` | What it does | Tests |
|---|---|---|
| `Sim/Line.lua` | the states of section 4 and every word: it is told what happened, and knows what the row says at any time | `tests/test_line.lua` |
| `Adapters/Line.lua` | hears the client's events and decides which line each belongs to; sends the row out as `LINE_ROW` | `tests/test_line_ears.lua` |
| `Adapters/LineKeys.lua` | which key casts, how the player reels, whether the game can be heard, other fishing addons. It only reads | `tests/test_line_keys.lua` |
| `UI/LineRow.lua` | draws the row; its place, and moving it in Edit Mode | `tests/test_linerow.lua` |
| all of them, in the whole addon | twenty lines, and what can come between | `tests/test_line_session.lua` |

Beside these: the four casts in `Data/FishingSpells.lua`, account schema 6 in `Core/SavedData.lua`, the "Fishing row" checkbox in `UI/Options.lua`, the toast's place in `UI/CatchToast.lua`, and in `UI/Popups.lua` no sound while a line is out.

**The contract between the two `Line.lua`:**

1. Each cast has a number, counted from 1 in a session. The adapter alone decides which line an event belongs to, and tells it with that number.
2. The newest line that has been out counts for the row. What is told of an older one changes nothing there, but its catch counts for the trip.
3. A line only moves forward: out, gone, missed, loot, closed. What is told of a step that it has reached or passed changes nothing.
4. So with one event of a line missing, doubled, late or secret the row is right or says less, but for three seconds at most. With more it may be wrong, and is right again with the next line.

**What differs from the text above, and why**

| Above | As built | Why |
|---|---|---|
| "In the tank" (section 4) | "Joined the tank", "To the Reserve", "No room: restocked" | the trip panel's words. They stay true when the fish is moved later |
| Glimmer in the row (section 4) | only for a fish that went back to the water | it is what the fish was given back for |
| A trip ends when the pole leaves the hand, on mounting or at a loading screen (section 4) | the closing line comes then, once something was caught. The sums go on until five played minutes without a cast or a catch, or a `/reload` | so the line and the trip panel always say the same |
| "Swimming, mounted, running: row hidden" (section 7) | a catch, a miss and the closing line finish their seconds first | they ask for no key press, and they are still true |
| The key cap (section 3) | only for a key that casts now: a button of Blizzard's bars that he can see and use, and no window, text box or other cast in the way. On another addon's bar or in a macro: "Cast" without a cap | a wrong key is the worst that the row can say (P63) |
| One line for each fish (section 4) | a stack, or two fish in one loot, share a row: the best one, "and 1 more" | one row for each line that was cast |
| "The rest ends after 4 s" when no loot opens (section 4) | the words of a reeled line end after 2 s without a loot | a loot that comes later is given to no line. The 4 s are step 2's, for the key |
| nothing | a line that broke is not called reeled in: a fall, a step, a mount, water, another spell or channel, a mob's loot and death are told with its end, or just before it. A loot of its own that comes all the same brings the words back | the words asked for a bobber that was gone |
| no cap when an NPC or enemy is targeted (section 4) | the mouse picture, unless the game's `anyinteract`, on which the key acts, is the bobber too | P53. The mouse always works |
| nothing | the dead see no row, nor does one whose channel the client keeps secret while we know of no line | they can cast nothing; and [3] would throw a line away that may be out (P52) |
| nothing | a fish whose receipt comes when the next line is out already has no row, and counts in the closing line | it would stand over a line that it is not from |
| Two places touched in Living Barrel (section 10) | four files: `Core/SavedData.lua`, `UI/Options.lua`, `UI/CatchToast.lua`, `UI/Popups.lua`. The view got no new field | the switch, the saved place and the silent toast need them. Kinship comes with step 3 |

**Limits we know of.**

- What ends a line and leaves no trace looks like reeling in for 2 s: Escape perhaps, a talk with an NPC, or another pole in the hand.
- What has no event is seen at the next look, a second later at most: that you begin to swim, or to type. So long a key may stand there that does nothing.
- If the client never tells that a loading screen is over, the row and every toast wait for the next one. The entry into the world comes before that end, and a toast would run its time behind the picture.

**Numbers to tune.** Each stands with its reason in the `TUNABLE` table of its file, all provisional.

| Table | Numbers (seconds, or units on the screen) |
|---|---|
| `Sim/Line.lua` | prompt 10, land 1.5, rest 1, channel 30, longest 31, nearEnd 0.5, reeled 2, loot 60, receipt 1, catch 3, miss 3, closing 4 |
| `Adapters/Line.lua` | look 1, spare 1, loots 8 |
| `UI/LineRow.lua` | bottom 240, iconLeft 4, textTop 5, keyRoom 26 |
| `UI/CatchToast.lua` | bottom 250 |
