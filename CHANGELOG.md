# Changelog

What changes for you as a player, newest first. Nothing has been released yet, so everything stands under Unreleased.
The [README](https://github.com/Zanzagar/azeroth-aquarium#progress) says what has been confirmed in the game and what has
only passed automated tests.

## Unreleased

### Living Barrel, the first playable milestone

- **Your catches live in the tank.** Every fish you really catch while fishing is saved with its own grade, weight, rarity and
  traits. Your first four move into a rain barrel, and good ones that find no room go to the Reserve.
- **Care without punishment.** Fish get hungry and sulk, but they never die. Feeding is free, one click feeds them all, and a
  chat line tells you when it is time.
- **Glimmer.** Content fish shed motes of it. Click one while it falls for half as much again, or sweep the floor. It buys larger
  tanks, from the Banded Cask on.
- **Keeper levels 1 to 10**, a rested bonus, and Tide's Favor, which makes sure bad luck ends.
- **A card for every fish**, with its name, size, rarity and where you caught it. You can name fish, move them, swap them in
  from the Reserve, or release them. A released fish can come back for 24 hours.
- **A fish journal** for the seven starter waters, and a trip summary that keeps count while you fish.
- **Messages** for a new species, a rare catch and a new level. They wait for a quiet moment, never cover a fight, and can be
  switched off.
- Fish that an earlier test build recorded move into the tank as its first residents.
- New commands: `/aquarium feed`, `/aquarium sweep` and `/aquarium buy`.

### The Line Home, step 1: the fishing row

- **One small row above your cast bar** says what your next press does, then what you caught and what became of it. It shows a
  miss, and what the trip brought when you stop.
- **It names a key only when that key really works.** While you type, have a dialog open or use another fishing addon, it names none.
- **It never hints at a bite.** No addon can know when a fish bites, so nothing in the row moves or sounds while you wait.
- **It stays out of the way:** never in a fight or an instance. Drag it in Blizzard's Edit Mode, or switch it off in the options.

### The addon

**New**

- **A tank window** in Blizzard's own style. It shows the fish you catch as icons. You can move and resize it, and it stays
  where you left it. Open it with `/aquarium`.
- **Keep watch**, the tank in full screen. Open it with the lantern on the tank or with `/aquarium watch`. It can also open
  by itself when you go AFK. Moving, casting or Escape closes it, and it stays away in fights and instances. It gives no
  rewards for being away.
- **An options page** under Options → AddOns → Azeroth Aquarium: what the tank does when you are AFK (it pauses unless you
  choose Keep watch), and its sounds.
- **Two 3D looks** for the fish, `/aquarium render scene` and `/aquarium render models`. Icons stay the default.
- **Catches told apart** from all other loot, and sorted into fish, junk, coins, treasure and the rest.
- **A snapshot of your tank** at every logout and `/reload`, for Spyglass.
- **Saved data that upgrades itself.** A save from a newer version is left alone.
- **A test log** for the first fishing sessions, with `/aquarium checklist` for the steps.

**Fixed**

- A fish is no longer missed when its loot window first opens empty (December 25).

### Spyglass, the Windows companion

**New**

- **Your last saved tank on the desktop**, in a window that can stay on top, lose its border or leave the focus to WoW.
- **A screensaver** with your tank at night on the monitor you choose. Spyglass sets it up, checks it and removes it.
- **A status panel** that says what is on show, when it was saved, and from which account.
- It keeps the last good copy when a save is damaged, never writes into the WoW folder and never goes online.
