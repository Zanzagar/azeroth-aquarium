# Fishing-interface addons, and what an addon may do while the line is out
Date: 2026-12-25 · Status: research

The owner asked what the one-key fishing addons do well, what we could borrow, and what we could add. This joins four studies of the
same day into one document. It covers the minutes **at the water**; `competitor-addons.md` covers tanks and collections.

## Summary

- **"Fishing Forever" is most likely Forever Fishing** (Hamish336, 2.43M downloads, "true one button fishing"). An addon literally called Fishing Forever has 23,329. The owner has none of them installed, so this stays a guess. [I/L] (§1)
- **One-key fishing is a commodity.** CurseForge lists 513 projects for "fishing" on 1.60.1. Of 32 archives unpacked, 27 cast and reel with one key through the game's own `INTERACTTARGET` action. Doing the same would not set us apart. [L/V] (§2)
- **"One click" means two presses of one key per fish:** one casts, one reels. The number of actions is the same as by hand. What goes away is aiming the mouse at the bobber. [V] (§3)
- **No addon knows when a fish bites.** Seven addon authors say so, and no event in the client names it. A bite cue is the most common wish on Forever Fishing's page. [L/V] (§4)
- **Better Fishing (6.76M downloads) runs on Forever and shows nothing of its own** while the line is out. Fishing Buddy and Fishing Ace! are Retail-only. Angleur and Fishing Mode have Forever versions. [V/L] (§5)
- **Two addons already draw the cast as a scene** with a line, a bobber and that water's fish: Improved Forever: Fishing (MIT) and Fishing Companion (all rights reserved). In both the fish are decoration. [V] (§6)
- **None of the one-key and scene addons in §6 lets the fish live on.** Catches end as a row of icons, a list, or a rope that empties with the session. **Two tank addons do keep them:** My Aquarium and Vibe (`competitor-addons.md` §1, §2). Vibe also draws the cast with a bobber and flies the catch into its tank. In both a neglected fish dies, and nothing in the tank answers to the line. Joining the two, kindly, is the opening for us. [V/I] (§8)
- **The complaints are about manners, not features:** volume left wrong, keys not given back after a fight, weapons not put back, too much switched on at once. [L] (§7)
- **I found no written rule against a fishing interface or a one-key addon, and no Blizzard ruling for one either.** The EULA bans automated control. The leftover risk is the owner's to accept. [V] (§9)
- **No addon can promise to put settings back after a crash.** Saved data reaches the disk only at logout, `/reload`, quit and disconnect. The client's temporary settings may solve it; that needs a probe. [V/I] (§10)
- **The client allows what we need outside combat, on paper.** Nothing here has been seen by us on a real fishing line: the owner has not fished with the recorder on yet. [V/I] (§10)
- **Corrections:** OneCast is GPL-3.0 since 1.3.0, so its code cannot enter our MIT repository. Only four of the eight "Fishing" spell IDs fish. The player's own channel spell IDs are readable. (§11)

## Conventions

- **[V]** read in code, client data or an official page. **[L]** a store page, forum, wiki, comment or an author's claim. **[I]** my inference.
- A V on another addon's code proves what its code does, not that the client obeys. "Not seen in the client" applies to this whole document.
- Every web page was read on 2026-12-25. Archives were unpacked into their own folders and read as text. Nothing was run.
- Comment numbers are CurseForge comment IDs. Player names are left out.

| Alias | Path |
|---|---|
| `S/` | `~/.cache/azeroth-aquarium-scratch/session-1225/fishing-ui/` |
| `BF/` | `S/better-fishing/dl/` (Better Fishing in `bf66/`, Angleur in `ang2985/`, Fishing Buddy in `fb126/`, Fishing Mode in `fm/`) |
| `FO/` | `S/forever-addons/dl/`, each addon in `<name>/x/`; comments in `S/forever-addons/comments/`, listings in `S/forever-addons/cf-api/` |
| `NOW/` | `S/client-and-rules/ui-now/src/Interface/AddOns/`: Blizzard's interface source, build 1.60.1.71619, the build installed today |
| `DB2/` | `S/client-and-rules/db2/`: wago.tools rows for 1.60.1.71619 (`https://wago.tools/db2/<Table>/csv?build=1.60.1.71619`) |
| `FA/` | `~/.cache/azeroth-aquarium-scratch/refs/ForeverAPI/docs/` (client dump, build 70862) |
| `OC127/`, `TFL/`, `SR140/` | the OneCast 1.2.7, The Fishing Log 1.1.6 and SuperRod 1.4.0 archives of `competitor-addons.md` |

**Second check, 2026-12-25.** A critic read the sources again and corrected this document: the count of one-key addons, who keeps the fish, bindings in combat, temporary settings, crash safety, the sound manners of WoW Fish Counter, what The Fishing Log does beside a rival, the EULA wording and the forum MVP's post.

Spot-checked while writing the first version: the count, Better Fishing's key code, OneCast's and Improved Forever's licence files, Angleur's loot protection, Fishing Companion's bite window, Hooked!'s dip scan, WoW Fish Counter's sound code, and Blizzard's lines on interact, loot and spell secrecy.

---

## 1. Which addon the owner means

| Candidate | Slug, project | Downloads | For and against |
|---|---|---|---|
| **Forever Fishing** (Hamish336) | `forever-fishing`, 1708816 | 2,430,039 | The most-downloaded Forever-only fishing addon in the search. Its page headline is "true one button fishing". He also wrote "the better fishing and forever fishing addons", and both are real titles [L] |
| FishFry - Fishing Forever | `fishfry-forever`, 1602599 | 1,162,943 | The name contains his words [L] |
| Fishing Forever (MrAjax) | `fishing-forever`, 1701825 | 23,329 | The exact name, but small [L] |

All three cast and reel without aiming, so the answer does not change the advice. [V]

## 2. The field at a glance

| Addon | Forever? | Downloads | Version read | Licence | How we may use it |
|---|---|---|---|---|---|
| Better Fishing (709520) | yes, since v63 (2026-09-25) | 6.76M, all clients | v66, 2026-10-21 | all rights reserved | ideas only |
| Angleur (893895) | yes, own file list | 2,012,097, all clients | 2.9.85, 2026-12-09 | all rights reserved | ideas only |
| Fishing Mode (720439) | yes, since v1.8.0 | 29,896 | v1.8.0, 2026-10-05 | **MIT** | may be studied; nothing copied |
| Fishing Buddy (15093) | **no**, Retail 11.0.x | 16,493,070 | 1.26, 2024-12-28 | page: all rights reserved; library headers: CC BY-NC-SA | ideas only |
| Fishing Ace! (13845) | **no**, Retail | 629,662 | 0.9.13, 2024-10-14 | page: all rights reserved; header: CC BY-NC-SA | ideas only |
| Forever Fishing (1708816) | Forever only | 2,430,039 | 0.9.330, 2026-12-13 | all rights reserved | ideas only |
| FishFry (1602599) | yes | 1,162,943 | 2.1.9, 2026-12-09 | all rights reserved | ideas only |
| OneCast (1759549) | Forever only | 284,956 | 1.4.2, 2026-12-25 | **GPL-3.0** since 1.3.0 | ideas only: GPL code cannot go into our MIT repository |
| Schmendrick (1800052) | yes | 223,902 | 1.2.32, 2026-12-25 | all rights reserved | ideas only |
| Fishing Forever (1701825) | yes | 23,329 | v1.0.2, 2026-11-13 | "Custom License", none in the zip | ideas only |
| Improved Forever: Fishing (1755542) | yes | 10,632 | 1.0.0, 2026-12-23 | **MIT** | may be studied; nothing copied |
| WoW Fish Counter (1294461) | Retail and Forever | 5,103 | 1.4.8-r2, 2026-12-19 | page: **MIT** [L]; the zip has licence files only for the data it bundles | may be studied; nothing copied |
| Hooked by cdaz (1808713) | yes | 5,696 | 2.9.19, 2026-12-06 | none in the zip | ideas only |
| Fishing Companion (1852902) | yes | 3,690 | 1.1.26, 2026-12-21 | all rights reserved | ideas only |
| Hooked! by Bollinea (1760811) | yes | 1,663 | 2.3.3, 2026-12-20 | all rights reserved | ideas only |
| Fishing Alert (1815216) | yes | 1,329 | 0.7.0, 2026-12-01 | **MIT** | may be studied; nothing copied |
| SuperRod (1797782) | Retail and Forever | 314 | 1.5.1, 2026-12-01 | page: all rights reserved; file: MIT code, art reserved | ideas only |
| Splash Fish (1777026) | yes | 200 | 0.3.0, 2026-10-31 | all rights reserved | ideas only |
| Fishing Survivor (1882838) | yes | 12 | 0.16.1, 2026-12-18 | all rights reserved | ideas only |

Downloads [L] from the store pages; versions and licences from the TOC and licence files [V] where a zip was read. CurseForge counts all clients together, so Forever-only numbers for Better Fishing and Angleur do not exist.

The four archives without `INTERACTTARGET` are Angler's Journal, Campfire Games, FishSound, and Improved Forever: Fishing, which leaves reeling to the game's own button. A fifth, Lueur, names the action only to let the player bind the game's own key (`FO/lueur/x/Lueur/Settings.lua:666-712`). The other 27 point a key at it while the line is out. [V, each binding line read]

Two tank addons are not in this table, because they do not help with the cast: My Aquarium (all rights reserved) and Vibe (no licence granted). `competitor-addons.md` §1 and §2 cover them.

## 3. How one key casts and reels

1. Out of combat, an override binding points the key at a hidden secure button, or at the Fishing spell.
2. The player presses. The cast is his own press.
3. When the Fishing channel starts, the same key is pointed at the game's own "Interact With Target" action.
4. The player hears the splash and presses again. When the channel stops, the key goes back.
5. In combat ordinary addon code can change none of this. Two ways hand the key back as the fight starts:
   - **At the event.** "Combat lockdown begins after the PLAYER_REGEN_DISABLED event fires" [L, S11]. OneCast and Angleur 2.9.85 clear keys and settings there (`FO/onecast/x/OneCast/OneCast.lua:1786-1793`; `BF/ang2985/Angleur/init.lua:849-858`) [V].
   - **By a secure state driver** on `[combat]` that calls `self:ClearBindings()`. Blizzard's code for it loads on Forever (`NOW/Blizzard_RestrictedAddOnEnvironment/RestrictedFrames.lua:537-539`, `SecureStateDriver.lua`, TOC `camelot`) [V]. Fishing Companion (`Input.lua:372-377`), Schmendrick (`Core/SmartButton.lua:12-26`), Tresenfischer (`Core.lua:344-345`), FishFry (`UI/ContextualFishingKey.lua:12`) and WoW Fish Counter (`FishingButton.lua:11-27`) ship one [V]. OneCast's header calls these templates "out" on Forever (`OneCast.lua:3-4`); that looks like an early-beta fault, reported fixed in build 70009 [L].
   - Settings have only the first way: Angleur's `SetCVar()` was blocked once a fight had begun (100015338, L).

Clearest examples: `BF/bf66/BetterFishing/BetterFishing.lua:146-156,303-312,365-378`; `FO/fishing-forever/x/FishingForever/FishingForever.lua`; `FO/onecast/x/OneCast/OneCast.lua:583-591,995-1023` [V]. The action itself is Blizzard's: `InteractUnit("anyinteract")`, `NOW/Blizzard_FrameXML/Bindings_Camelot.xml:1140-1142` [V].

**Nobody uses the key the player already has.** In the 39 unpacked folders of both studies (some are versions of one addon), only two addons read the action bar at all, and both look for a macro of their own (`FO/fishing-companion/.../Input.lua:641-650`, `FO/forever-fishing/.../Systems.lua:116-124`). [V for a text search, not for every line]

**What they change to make the bobber easy to reach:**

| Setting (client default) | Better Fishing | Angleur (Forever) | Fishing Mode | OneCast | WoW Fish Counter |
|---|---|---|---|---|---|
| `SoftTargetInteract` (1: gamepad only) | 3 | 3 | 3 | 3 | **left alone**; asks the player to turn on the game's option |
| `SoftTargetInteractArc` (0: straight ahead) | 2 | 2 | 2 | 2 | left alone: "Aim toward the bobber" |
| `SoftTargetInteractRange` (10 yards) | 60 | 15 | 20 | 30 | left alone |

Defaults: `FA/cvars.md:1544-1549` [V]. Values from each addon's code [V]; WoW Fish Counter's words from its `ONE-BUTTON-FISHING.txt` [L].

**So how much must be changed is open.** The bobber lands 10 to 20 yards away (`DB2/SpellRange`, V), beyond the default range of 10. But the client's own help text says that the range is not a hard cutoff "for something you can interact with right now" while `SoftTargetInteractRangeIsHard` is 0, its default (`FA/cvars.md:1549` V). WoW Fish Counter is written for the stock range, Angleur's author removed his camera scanner in November, and Forever Fishing's author says Blizzard raised the bobber's range in October (8642659, 8554126, L). Probe P53 must settle it. The fewer settings we borrow, the better.

**Double right-click** is the other way in (Better Fishing as an option, Angleur, OneCast, Fishing Forever, Fishing Buddy). It borrows the camera button and needs care: a 0.2 to 0.4 s window, giving the button back on release, stopping the camera. It is also a known source of trouble: "any time I try to use right click to even turn my character, it thinks I want to fish" (Fishing Buddy 5705947, L).

## 4. The hard limit: the bite

- **No event.** None of the 1,816 events documented for 71619, nor the 2,069 in the live dump, names a fish, bobber, bite or hook. No API hears game sound. [V] (`NOW/Blizzard_APIDocumentationGenerated/`, `FA/api.json`)
- **Seven authors agree:** Angleur (8674480), Forever Fishing (8663042), FishFry (100040848), Improved Forever (8679090), Fishing Alert and Hooked by cdaz (listings), Fishing Companion (`Journal.lua:510`). [L; the last V as a code comment]
- **Players ask all the same.** 15 different people on Forever Fishing's page, by keyword search among 191 commenters. Several speak for someone who hears badly (100045256, 100128992). [L]

**What the game does tell, after the fact** [V]: the cast starting and ending; the loot; and two different misses as error text, "No fish are hooked." (pressed too early) and "Your fish got away!" (`DB2/gs.csv`, `ERR_FISH_NOT_HOOKED`, `ERR_FISH_ESCAPED`).

**Substitutes in use**

| Substitute | Who | My view |
|---|---|---|
| Splash louder, the rest quieter | almost everyone | helps; also the top source of complaints (§7) |
| A marker on the bobber, so the eye can watch it dip | Fishing Alert, OneCast, Lueur, Schmendrick | honest, and useful for deaf players |
| A "bite likely" window learned from past casts | Fishing Companion (40 casts per water, needs 5), Hooked by cdaz (150, needs 6) | honest, but nobody has published how Forever spreads its bites, and it turns waiting into watching a bar |
| "Perfect catch" within half a second | Hooked! by Bollinea | its code looks for a bobber frame among the children of `WorldFrame`; its own comment calls that a "SPIKE" with a fallback of "no perfect-catch" (`Engine.lua:14-18`). The bobber is not an interface frame, so I expect it never fires [I] |

**A cue the game itself has:** the option "Interact Key Sound Cue" plays a sound "when you become able or unable to interact with a target" (`DB2/gs.csv`, `NOW/Blizzard_SettingsDefinitions_Frame/Controls.lua:98`, V). Whether it sounds at the bite is untested (P55). It needs the Interact Key switched on **and bound to a key**: the client refuses it otherwise (`ENABLE_INTERACT_SOUND_OPTION_ERROR`, V). So the test is three clicks, not one.

**One line not to cross:** inferring the bite from the movement of the bobber's nameplate. It may be possible, but it works around a protection that authors say exists to stop bots. [I]

## 5. The established ones

- **Better Fishing.** One key, or an optional double right-click, and nothing else: no pole, lure, gear, catch list or display. v66 adds forced fishing auto-loot and hiding of name plates. With its sound option on, it changes the volume on every cast. Weak points in its code [I from V]: settings come back only after a fight ends, name plates are not restored at logout, and the original values live only in memory. The CurseForge comments API returned no comment for it.
- **Angleur.** One movable icon shows **what the next press will do**; a right-click puts the addon to sleep (`translations/enUS.lua:44,49`). While loot is open the key does nothing (`lootProtection.lua`). It never changes a key that is held down, after that caused a bug (`AngleurForever.lua:382-386`). It also swaps rods and applies bait, and draws complaints for it (§7). [V/L]
- **Fishing Mode** (MIT). A mode you switch on: two keys work only inside it, and an overlay names them. It pauses in combat and while mounted. [V]
- **Fishing Buddy.** Treats fishing as a **session**: it ends after 60 s without a cast or 20 yards of walking. Its text list of what was caught here is what many players loved: "Tracking fish makes fishing itself more interesting" (7188832). It hands the original sound settings to its saved data at logout and restores them at login (`FishingBuddy.lua:1632-1687,1820-1823`). That covers a logout, not a crash. [V/L]
- **Fishing Ace!** The small version of the same. Its README admits that casting over an open loot window can lose a catch. [L]

## 6. The ones made for Forever

- **Forever Fishing.** One key (Space by default) prepares gear, applies a lure, casts and reels. A bar with flyouts, an optional 180 x 10 cast bar, voice lines for a catch or a miss, optional hiding of the interface. 86,881 lines of Lua. Praise: "it made me actually kinda like fishing after 20 years of ignoring it" (100079646). [V/L]
- **Improved Forever: Fishing** (MIT), the closest to our idea. A pole in hand is "not fishing yet", and one line says how to start and stop (`Mode.lua:1-17`). Every cast is a scene: the bobber flies out on its line, **time is a light running along the line**, up to eight fish of this water circle, caught species in colour and the others as dark shapes (`CastBar.lua:494-505`). Too early and got away look different. Catches fly onto a rope at the side. (`CastBar.lua:1-36`) It moves the camera. Its fish nose at the bait at random. [V]
- **Fishing Companion.** A 362 x 134 scene with the learned bite window drawn in gold on the line. Its fish are the ones you catch most here at this hour. [V]
- **SuperRod 1.5.1.** A band of water along the bottom of the screen shrinks as the cast runs out. Off by default. It is new since our study of 1.4.0. [V]
- **OneCast.** Fades the interface instead of hiding it, because hiding it from an addon spoils Blizzard's own frames (`CleanView.lua:5-18`). Marks the bobber. Routes between pools. [V]
- **WoW Fish Counter** (MIT by its page). The best sound manners I read, though not silent ones: music and ambience go to a quarter of the player's **own** level, but **Sound Effects go to full**. A value the player changes meanwhile is left alone, and all of it returns 60 s after the last cast, in a fight, on mounting and at logout. The old values sit in saved data and are restored at login (`FishingAudio.lua:9-61`). [V]
- **Fishing Alert** (MIT). For deaf and hard-of-hearing players: a marker on the bobber, and a flash at the screen's edge when a fish escapes or time runs out. [L/V]
- **Fishing Survivor.** A full action game while the line is out. A missed fish becomes a predator. It has nothing to do with fish as fish. [V/I]

### What each shows and does while the line is out

Y = yes, P = partly, - = no, ? = not checked. From code unless marked L.

| | Better Fishing | Angleur | Forever Fishing | OneCast | Fish Counter | SuperRod | Improved Forever | Fishing Companion |
|---|---|---|---|---|---|---|---|---|
| One key casts and reels | Y | Y | Y | Y | Y | Y | P (the game's button reels) | Y |
| Says what the next press does | - | Y (icon) | ? | ? | P (which way to reel) | ? | Y (one line) | Y ("Next press", L) |
| Shows the time | - | - | bar | - | - | shrinking water | light on the line | light and countdown |
| Draws a scene | - | - | - | - | - | Y | Y | Y |
| Shows this water's fish | - | - | - | - | - | - | Y | Y |
| **The fish live on afterwards** | - | - | - | - | - | - | - | - |
| Marks the real bobber | the game's icon | the game's icon | the game's icon | Y | - | the game's icon | - | P |
| Tells the two misses apart | - | - | Y (voice) | Y (count) | - | - | Y | P |
| Changes the sound | per cast | per cast or session | Y | per cast | per trip: music to a quarter, effects to full | Y | - | Y |
| Lure on the same key | - | Y | Y | Y | P | Y (L) | P | Y |
| Swaps the rod | - | Y | Y | Y | Y (L) | Y | - | Y |
| Can hide the interface | - | - | Y | fades it | - | Y | Y | Y |

## 7. What players praise and complain about

**Praise** [L]: relief from aiming; ease for people with pain or one usable hand ("I am disabled in my arms and this helps me so much", Fishing Mode 6289791); the list of what they caught; small addons that do one thing.

| Complaint | Evidence [L] | What it teaches us |
|---|---|---|
| Volume stuck or far too loud | Fishing Buddy 5640214, 5893756, 8322600 (2022 to 2026); Angleur 7797577, 8014534; Forever Fishing 100140188 | make other things quieter, never the splash louder; per trip, not per cast; give it back after a crash too |
| Keys or settings stuck after a fight | Angleur issue 47, 100015338 ("when hit by aggro while fishing") | hand everything back as the fight starts |
| Weapons not put back | Angleur 8715212, 100012489; Fishing Mode 8683056 (out of the mode without gear) | do not swap gear |
| Too much, and all of it on | Schmendrick 8743233 ("it does TOO MUCH"); Forever Fishing 100047318 ("bloat features") | one quiet thing; ask before anything else |
| The screen flashing at each catch | Forever Fishing 8713866 | no hiding of the interface |
| Two addons fighting over one setting | Lueur's largest complaint (`FO/lueur/.../CVars.lua:7-11`) | borrow nothing while another fishing addon is loaded |
| A setup window at every login | Angleur 8479001 ("starting every time i reload") | one question, once, never at login |
| "Is it bannable?" | Angleur 8672553, 8289039 | say plainly what the key does and does not do |

## 8. What none of them does

1. **The wait has no weight.** Some fill it with fish that circle at random, some with another game. Two do look at past catches: Improved Forever colours the species you have caught, and Fishing Companion shows the ones you catch most here. But these are pictures of species. None is a fish the player owns, and nothing on screen stands for a gain. [V/I]
2. **The one-key and scene addons lose the fish after the catch; the tank addons ignore the line.** My Aquarium and Vibe keep caught fish in a tank (`competitor-addons.md` §1.2, §2.3). Vibe comes nearest to us: a drawn rod, bobber and countdown during the cast, then the bobber carries the fish's icon into the tank (`Core/VibeFishin.lua:1859-1877,2310-2376,3573-3589`). Its cast picture is a separate small window, its fish starve an hour after a meal, and the wait changes nothing in the tank. Tresenfischer turns catches into stock for a tavern game. [V for Vibe's and My Aquarium's code; L for Tresenfischer; I for the comparison]
3. **Nobody is both quiet and alive.** Fish Counter has the manners and no scene. The scene addons move the camera, hide the interface or change the volume. [V/I]

## 9. Rules

| Text | What it says | Tag, source |
|---|---|---|
| Blizzard EULA §1.C "Cheating", revised 2024-03-21 | bans "bots; i.e. any code and/or software, not expressly authorized by Blizzard, that allows the automated control of a Game". The same clause is much wider: also "methods not expressly authorized by Blizzard ... influencing and/or facilitating gameplay" that give an advantage, and software that "changes and/or facilitates the gameplay". Read by the letter, that could cover most addons; Blizzard "may, at its sole and absolute discretion, allow" third-party interfaces | V [S1] |
| UI Add-On Development Policy, reposted 2018-11-19 | eight rules (free, visible code, no ads and so on). Nothing on input, automation, macros or fishing | V [S2] |
| Customer Support post on an autoclicker, 2023-03-19 | "Automation of any type is not allowed." | V [S3] |
| In-Game Code of Conduct | reportedly: "Using third-party programs to automate any facet of the game ... is considered cheating." The page sits behind a login; read second-hand | L [S4] |
| One-key fishing addons | **no Blizzard ruling found.** Five US Forever threads on fishing addons hold no post marked as staff. A volunteer forum MVP, not staff, called reeling with the Interact Key "100% ok" and "built into the game on purpose" (thread about Better Fishing, 2026-07-06). **That does not clear an addon:** the same post says "There are no addons or macros involved at all", and the writer fishes with two keys, one for the cast and one for Interact | V for the absence there [S5]; L [S6] |
| Bans | One Forever player reports a suspension "for botting or using 3rd party software" while fishing on one account and playing another (2026-11-05). The cause is unknown, and no addon is named | L [S12] |

**Where the line runs, as I read it** [I]. Inside: one press casts, a later press timed by the player reels, and a key may change its meaning. Over it: anything that decides *when* to press, one press that yields several casts or a chain of actions, and **any program outside the game** that listens for the splash, watches the screen or sends a key. So the Windows companion must stay out of live fishing entirely, even as a hearing aid.

## 10. What the client gives an addon (Forever 1.60.1.71619)

| Topic | Fact | Tag, source |
|---|---|---|
| The cast | 7620, 7731, 7732 and 18248 summon object 35591, the bobber, and need a pole in hand. The channel lasts 30 s, no cast time | V `DB2/SpellEffect`, `SpellEquippedItems`, `SpellDuration` |
| The look-alikes | 1240948, 1240959, 1240970 and 1240983 are also called "Fishing" and open the recipe window | V `DB2/SpellEffect` (effect 47) |
| What ends the line | moving, jumping, going under water, another action, using an item, looting. Not turning, not damage | V flags / decoding I, `DB2/SpellInterrupts` |
| Reading the own cast | secret only for units that are "not the player or their pet"; all 120 own channel starts in our two captures were plain, none of them Fishing | V `NOW/.../SecretPredicatesDocumentation.lua:115-117`; `fixtures/captures/` |
| Combat | Fishing cannot be cast in combat. Ordinary addon code cannot change override bindings there; a secure state driver can (§3). In all 156 recorded fights `PLAYER_REGEN_DISABLED` came first, before the restriction | V (captures, counted again; Blizzard's secure code); L for the ban on ordinary code [S7, S11] |
| What a crash leaves | Saved data is written at logout, `/reload`, quit and disconnect, never in between, so a note made during the session is lost. Whether a changed **setting** survives a crash is unknown. Schmendrick's code: "after a hard crash the last state may be lost. No promise beyond that" (`CVarGuard.lua:12-13`) | V for the code; L [S13]; `companion-data-channel.md:8` |
| Where the settings live | Auto Loot is kept per account, Master Volume in the one `Config.wtf` for the whole PC | V (`WTF/`, 2026-12-25) |
| The player's own button | `C_ActionBar.FindSpellActionButtons`, `GetBindingKey`, `IsKeyDown`, `SetOverrideBinding` and `ClearOverrideBindings` exist | V `tools/forever_globals.lua:7121,20112,24048,41385` |
| The bobber on screen | only through the name plate the game gives it when interact icons or plates are on | V in several addons' code |
| Bobber art | model file 201000, drawn by three addons; the client also has the atlases `Cursor_Fishing_32` and `_64` | V; none seen by us |
| Loot window | hiding it ends the loot (`CloseLoot()`), so a catch line must be drawn from the receipt | V `NOW/Blizzard_UIPanels_Game/Mainline/LootFrame.lua:212-218` |
| Temporary settings | `C_CVar.SetTempCVar` and `RemoveTempCVar` exist, and Blizzard's gamepad mode uses them for these very settings. Three Forever addons call them for other settings: Forever Fishing for the auto-loot speed (`Core.lua:1168-1192`), Improved Forever (`View.lua:141-143`) and Fishing Companion (`Pad.lua:1213-1238`) for the camera. None uses them for interact, loot or volume | V `NOW/Blizzard_APIDocumentationGenerated/CVarDocumentation.lua` and the lines named; what is left after a crash is untested (P60) |
| Auto-loot without a saved setting | `C_AutoLoot.SetUseAutoLootToggle(bool)` carries no restriction flag. Blizzard's gamepad bar sets it around each interact, and Angleur calls it on Forever (`AngleurForever.lua:516`) | V `NOW/.../AutoLootDocumentation.lua`; what it does for a keyboard player is untested (P60) |
| Gamepad | Blizzard's main button already reels without aiming, and that mode rewrites `SoftTargetInteract` itself | V `NOW/Blizzard_GamepadActionBars/MainActionBarFrame.lua:195-206,252-266` |
| Pools | no list. Only a name while the mouse is over one | V `TFL/`, `OC127/` code |
| Lures | protected item use, so each needs its own press | V `OC127/Lure.lua:4-12` |

**The new angler's defaults** [V unless marked]: the Fishing button sits in the Professions window, not the spellbook; Auto Loot is off (`FA/cvars.md:92`); the Interact Key works for gamepads only. A long-time player wrote "for the life of me, I can't figure out how to fish" (forum 2423443, 2026-11-20, L).

## 11. Corrections to our documents

| Document | Says | Should say |
|---|---|---|
| `competitor-addons.md` §4, §5, §10 | OneCast: MIT (page), no licence file | GPL-3.0 since 1.3.0, with a licence file. Nothing of it can enter our repository. We read 1.2.7 without a licence file: ideas only as well |
| `competitor-addons.md` §3 | SuperRod has a decorative tank strip and environments | since 1.5.x also a full-width fishing overlay, off by default |
| `competitor-addons.md` §4 | downloads of 2026-12-01 | Forever Fishing 1.6M to 2.43M; OneCast 202K to 285K; Hooked! 464 to 1,663; The Fishing Log 98.8K to 358.7K |
| `forever-api.md` summary, §a1, §i | never identify Fishing from channel events, the spell ID is secret | true for other units. The player's own is plain; a Fishing channel itself is still unseen (P52) |
| `forever-api.md` §a3; `AzerothAquarium/Data/FishingSpells.lua` | match all eight IDs | only 7620, 7731, 7732 and 18248 fish. With eight, opening the recipe window counts as fishing (K46). Change after P52 |
| `fishing-log-addon.md:465` | "Outfit, lures, volume, secure cast: Avoid" | the owner's question reopens the volume and the key. Lures and outfits still touch real items, which he decided against (`owner-forks.md:114`) |
| `gdd.md:93,95` | "Passive, always", citing README.md:21-22 | the cited lines are gone, and they described the capture probe. It is a default, not an owner decision |
| `gdd.md` §6.1 rule 3 | spell IDs of channel events are secret | the reason is wrong for the player's own cast |

Corrections within today's four studies: the default interact range is **not** proven too short (§3); the sound-cue test needs a bound key (§4); Fishing Buddy is not the only addon that saves sound settings to disk, WoW Fish Counter does too (§6), and so do Fishing Companion, The Fishing Log, Schmendrick and OneKeyFishing. OneKeyFishing says its note also covers a crash (`Fishing/Mode.lua:1-3`); by the rule in §10 that holds only if the game saved after the note was made. [I]

## 12. Borrow, improve, leave

**Borrow as ideas** (our own code, words and art):
1. A session with a clear start and end (Fishing Buddy, Fishing Mode, Improved Forever).
2. One line that names the next press (Angleur, Fishing Companion).
3. The key rests while loot is open and never changes while held (Angleur).
4. Quieter surroundings, at a share of the player's own level, returned after the trip (WoW Fish Counter).
5. Old values on disk, restored at login (Fishing Buddy, WoW Fish Counter).
6. Time told by the line itself, and two misses told apart (Improved Forever).
7. A still marker on the bobber for those who cannot hear (Fishing Alert, OneCast).
8. Agreeing who does what beside another fishing addon. The Fishing Log and FishFry share a small contract for this (`Compat.lua:1-40`), and Hooked by cdaz pauses its louder splash when Better Fishing is on (`Core.lua:1361`). Nobody stands down for every other fishing addon; that part would be ours.

**Improve:** fish on screen that are the player's own; a catch that goes on living; the key he already uses instead of a new one; one question instead of a wizard.

**Do not claim as ours:** a dark shape for a species not yet caught (Improved Forever), or a catch that flies from a bobber into a tank (Vibe).

**Leave:** bite alerts and timers that suggest one; timing scores and streaks; games during the wait; gear swaps and lure keys; camera moves; hiding the interface; anything outside the client.

## 13. Not found, not checked

- Any Blizzard statement for or against one-key fishing addons, in Forever or Retail.
- Whether any of this works for us in the client: no fishing window, bobber or soft target of ours has been recorded.
- How bite times are spread within a cast on Forever.
- The bobber's real maximum interaction distance.
- User reports on Better Fishing for Forever; a Wago page or repository for it.
- Which volume slider the splash follows (sound kit 3355).
- Which settings survive a crash or a lost connection, and whether the logout event comes when the connection drops.
- What "Fishing Buddy Forever" contains (one user calls it an AI-made clone). The licences of Lueur, Hooked by cdaz and Tresenfischer: none in their zips, pages not checked.
- How the drawn scenes look in motion. Only code was read. Forum or Reddit rankings: two searches found none.
- About 1,620 of Fishing Buddy's 5,033 comments were fetched; older ones were searched by keyword only.

## Sources

Addon pages: `https://www.curseforge.com/wow/addons/<slug>`. File lists: `https://www.curseforge.com/api/v1/mods/<project>/files`. Comments: the same address with `/comments`. All read 2026-12-25. Slugs and project numbers are in §1 and §2; `fishing-ace` is also at https://github.com/bob-schumaker/fishing-ace, Angleur's issues at https://github.com/LegolandoBloom/Angleur/issues.

- [S1] https://www.blizzard.com/en-us/legal/fba4d00f-c7e4-4883-b8b9-1b4500a402ea/blizzard-end-user-license-agreement
- [S2] https://us.forums.blizzard.com/en/wow/t/24534
- [S3] https://us.forums.blizzard.com/en/wow/t/1548247 (post 7)
- [S4] https://support.blizzard.com/en/article/7390 (login), quoted at https://kami-labs.fr/en/wow-forever/peche-en-un-bouton-wow-forever-bannissement/
- [S5] https://us.forums.blizzard.com/en/wow/t/2422386 , https://us.forums.blizzard.com/en/wow/t/2435898 , https://us.forums.blizzard.com/en/wow/t/2442825 , https://us.forums.blizzard.com/en/wow/t/2431357 (first 20 of 30 posts), https://us.forums.blizzard.com/en/wow/t/2434317
- [S6] https://us.forums.blizzard.com/en/wow/t/2323925 (posts 12, 16, 18); the same advice, again for two keys: https://us.forums.blizzard.com/en/wow/t/2421962 (post 13, 2026-11-24)
- [S7] https://warcraft.wiki.gg/wiki/API_SetOverrideBindingClick
- [S8] https://us.forums.blizzard.com/en/wow/t/fishing-is-a-mess/2423443
- [S9] Blizzard's Forever interface source: https://github.com/Gethe/wow-ui-source/tree/forever @ 2b3f093 (71619). Names for spell effects and flags: https://github.com/TrinityCore/TrinityCore
- [S11] https://warcraft.wiki.gg/wiki/API_InCombatLockdown
- [S12] https://us.forums.blizzard.com/en/wow/t/2402553
- [S13] https://warcraft.wiki.gg/wiki/Saved_variables
- [S10] The four studies: `S/better-fishing/notes.md`, `S/forever-addons/notes.md`, `S/client-and-rules/notes.md`, `S/our-vision/notes.md`. They hold more detail and every line reference.
