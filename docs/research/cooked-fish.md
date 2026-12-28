# Fish dishes of WoW Forever: what a caught fish is cooked into

Date: 2026-12-28 · Status: research

## Summary

- **28 Cooking recipes use a fish of `AzerothAquarium/Data/Species.lua`.** They make 28 different items, one for each cast. Dish, fish,
  reagents and spell were read from Forever's own client tables, build 1.60.1.71139, and are the same in 1.60.1.71619, the newest on
  2026-12-28. [1] V
- **24 of the 29 fish are cooked.** Oily Blackmouth (6358), Firefin Snapper (6359), Oil Covered Fish (6458), Stonescale Eel (13422)
  and Lightning Eel (13757) are in no Cooking recipe. [1] V
- **Two dishes may not be cookable in Forever** (232436 and 232438, see below). They are listed because the client has them, and
  a dish that nobody can cook does no harm in a list of what to watch for. I
- **Having a dish is no proof of having cooked it.** At least seven are also sold or dropped. The line "You create" is what tells them
  apart. L (see "For whoever listens")
- No page of Classic was needed: every row is Forever's own data.

Evidence tags are those of `forever-fishing.md` section 1: V verified, L lead, I inferred. Nothing here is client-verified.

## The dishes

`AzerothAquarium/Data/Dishes.lua` cites these rows by line, and `tests/test_dishes.lua` holds the two together: a line added above them
moves every citation. "Rank" is the Cooking skill that the recipe needs, "Recipe" the item that teaches it.

| Dish | Name | Fish | Made from | And | Rank | Spell | Recipe | Evidence |
|---|---|---|---|---|---|---|---|---|
| 787 | Slitherskin Mackerel | 6303 | Raw Slitherskin Mackerel | - | 1 | 7752 | 6326 | V |
| 6290 | Brilliant Smallfish | 6291 | Raw Brilliant Smallfish | - | 1 | 7751 | 6325 | V |
| 4592 | Longjaw Mud Snapper | 6289 | Raw Longjaw Mud Snapper | - | 50 | 7753 | 6328 | V |
| 5095 | Rainbow Fin Albacore | 6361 | Raw Rainbow Fin Albacore | - | 50 | 7827 | 6368 | V |
| 6316 | Loch Frenzy Delight | 6317 | Raw Loch Frenzy | Mild Spices (2678) | 50 | 7754 | 6329 | V |
| 21072 | Smoked Sagefish | 21071 | Raw Sagefish | Mild Spices (2678) | 80 | 25704 | 21099 | V |
| 6657 | Savory Deviate Delight | 6522 | Deviate Fish | Mild Spices (2678) | 85 | 8238 | 6661 | V |
| 251525 | Savory Whimsyfin Delight | 251524 | Whimsyfin | Mild Spices (2678) | 85 | 1252566 | 251526 | V |
| 4593 | Bristle Whisker Catfish | 6308 | Raw Bristle Whisker Catfish | - | 100 | 7755 | 6330 | V |
| 4594 | Rockscale Cod | 6362 | Raw Rockscale Cod | - | 175 | 7828 | 6369 | V |
| 8364 | Mithril Head Trout | 8365 | Raw Mithril Head Trout | - | 175 | 20916 | 17062 | V |
| 21217 | Sagefish Delight | 21153 | Raw Greater Sagefish | Hot Spices (2692) | 175 | 25954 | 21219 | V |
| 8957 | Spinefin Halibut | 8959 | Raw Spinefin Halibut | - | 210 | 1247741 | - | V, rank L |
| 6887 | Spotted Yellowtail | 4603 | Raw Spotted Yellowtail | - | 225 | 18238 | 13939 | V |
| 13927 | Cooked Glossy Mightfish | 13754 | Raw Glossy Mightfish | Soothing Spices (3713) | 225 | 18239 | 13940 | V |
| 13930 | Filet of Redgill | 13758 | Raw Redgill | - | 225 | 18241 | 13941 | V |
| 286152 | Plated Armorfish | 13890 | Raw Plated Armorfish | Soothing Spices (3713) | 225 | 1319313 | 286153 | V |
| 13928 | Grilled Squid | 13755 | Raw Winter Squid | Soothing Spices (3713) | 240 | 18240 | 13942 | V |
| 13929 | Hot Smoked Bass | 13756 | Raw Summer Bass | 2 Hot Spices (2692) | 240 | 18242 | 13943 | V |
| 13931 | Nightfin Soup | 13759 | Raw Nightfin Snapper | Refreshing Spring Water (159) | 250 | 18243 | 13945 | V |
| 13932 | Poached Sunscale Salmon | 13760 | Raw Sunscale Salmon | - | 250 | 18244 | 13946 | V |
| 13933 | Lobster Stew | 13888 | Darkclaw Lobster | Refreshing Spring Water (159) | 275 | 18245 | 13947 | V |
| 13934 | Mightfish Steak | 13893 | Large Raw Mightfish | Hot Spices (2692), Soothing Spices (3713) | 275 | 18246 | 13948 | V |
| 13935 | Baked Salmon | 13889 | Raw Whitescale Salmon | Soothing Spices (3713) | 275 | 18247 | 13949 | V |
| 238641 | Specklefin Feast | 4603 | 12 Raw Spotted Yellowtail | 4 Raptor Flesh (12184), 3 Raw Rockscale Cod (6362), Exquisite Spices (239017) | 280 | 1225762 | 238649 | V |
| 238642 | Grand Lobster Banquet | 13888 | 12 Darkclaw Lobster | 4 Turtle Meat (3712), 3 Buzzard Wing (3404), Exquisite Spices (239017) | 280 | 1225763 | 238650 | V |
| 232436 | Darkclaw Bisque | 13888 | Darkclaw Lobster | Drinkable Stratholme Holy Water (227813) | 300 | 470359 | 232437 | V, doubtful |
| 232438 | Smoked Redgill | 13758 | Raw Redgill | - | 300 | 470370 | 232443 | V, doubtful |

How each column was read:

- **Dish, fish, reagents, spell:** V. The spells of skill line 185, Cooking (`SkillLineAbility`), whose reagents (`SpellReagents`) hold
  a fish, and the item that each creates (`SpellEffect`, effect 24, one item). Names from `ItemSparse`. [1] Wowhead Forever's tooltip of
  each of the 28 spells names the same reagents, and that of 26 the same dish; those of 470359 and 470370 name no dish. [2] L
- **Rank:** V. `RequiredSkillRank` of the recipe's item, found through `ItemEffect` and `ItemXItemEffect`. [1] `SkillLineAbility` itself
  says 1 for every recipe. The wiki's table gives the same rank for all 28. [3] L
- **Spinefin Halibut (8957):** no item in the tables teaches it, so its 210 is the wiki's alone. [3] L
- **Specklefin Feast (238641)** takes two kinds of fish: 12 Raw Spotted Yellowtail (4603) and 3 Raw Rockscale Cod (6362). The list names
  the one that it takes most of. That rule is ours.

**The two doubtful ones** seem to come from Classic's Season of Discovery, as do the two feasts: each but Smoked Redgill needs an item that
Wowhead marks as added there. [2] I. The wiki says that "some recipes" of it "have carried over to Forever", and lists all four as new,
the doubtful two as sold by vendors. [3] L

- **Darkclaw Bisque (232436)** needs an item without a row in `ItemSparse` (227813, Drinkable Stratholme Holy Water), of which Wowhead
  says "May not be in WoW: Forever". [1][2]
- **Smoked Redgill (232438)** has all its rows. But Wowhead's tooltip of its spell shows no item made, as with the bisque. [1][2]
- The feasts need Exquisite Spices (239017), of which Wowhead says the same. But their tooltips speak of being "Well Fed", as every other
  food here that restores health does, and the doubtful two still have the older "If you eat for 10 seconds". [2]

## Not in the list

| Item | Why |
|---|---|
| Fillet of Frenzy (5476) | Named beside the fish dishes in `forever-fishing.md:83`. It is made from Soft Frenzy Flesh (5468), which is no fish of ours. [1] V |
| Blackmouth Oil (6370), Fire Oil (6371), Stonescale Oil (13423), Elixir of Giant Growth (6662) | Made from our fish, but not by Cooking. [1] V |
| Fish Bowl (279967), Fishing Rack (279965), Fish Chunks (206345) | The same. [1] V |
| Clam and crab dishes, Murloc Fin Soup (3663), Briny Seafood Stew (274971) | Seafood, but from no fish of ours. [1] V |
| Seasonal Fish Steaks (273295) | No spell of the client's tables creates it. [1] V |

## For whoever listens

- A cooked dish arrives with the chat line `LOOT_ITEM_CREATED_SELF` or `LOOT_ITEM_CREATED_SELF_MULTIPLE` (`curator-addon.md:267`).
  What it says in Forever is still open: `docs/design/gdd.md`, probe P10.
- These are sold by vendors or dropped by creatures as well, so a dish that turns up in the bags was not always cooked: 787, 4592, 4593,
  4594, 6887 and 8957 are sold and dropped, 8364 is dropped. [4] L

## Sources

1. Forever client tables, build 1.60.1.71139, through wago.tools: `https://wago.tools/db2/<table>/csv?build=1.60.1.71139` for
   `SkillLineAbility`, `SpellReagents`, `SpellEffect`, `SpellName`, `ItemEffect`, `ItemXItemEffect`, `Item` and `ItemSparse`; the same
   eight for 1.60.1.71619. Read 2026-12-28. They are base files without the server's hotfixes.
2. Wowhead Forever tooltips: `https://nether.wowhead.com/forever/tooltip/spell/<spell>` and `/item/<item>`. Read 2026-12-28.
3. warcraft.wiki.gg, "Forever cooking recipes": https://warcraft.wiki.gg/wiki/Forever_cooking_recipes. Copy of 2026-12-01; on 2026-12-28 the
   site refused the reader.
4. QuestieDB for Forever, v1.1.7 (`forever-fishing.md`, source 12): the fields `vendors` and `npcDrops` of its items, decoded 2026-12-01.
