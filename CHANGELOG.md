# Changelog

What changes for you as a player, newest first. Nothing has been released yet, so everything stands under Unreleased.
The [README](https://github.com/Zanzagar/azeroth-aquarium#progress) says what has been confirmed in the game and what has
only passed automated tests.

## Unreleased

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

- **A 3D reef.** Your fish swim in a drawn reef with light, plants and jellyfish, by day in the window and by night in the
  screensaver. It is the standard look. *2D* is still there in Status, and Spyglass goes back to it by itself on a PC that is
  too slow for the reef.
- **The reef on every monitor.** While the screensaver runs, the other monitors show the same reef without fish.
- **One tank across all your monitors**, if they stand side by side: choose *Both displays, as one tank* in Status, and your
  fish swim from one to the next.
- **Monitors that come and go** while the screensaver runs are covered at once, and your fish are never left on one that is gone.
- **Your last saved tank on the desktop**, in a window that can stay on top, lose its border or leave the focus to WoW.
- **A screensaver** with your tank at night on the monitor you choose. Spyglass sets it up, checks it and removes it.
- **A status panel** that says what is on show, when it was saved, and from which account.
- It keeps the last good copy when a save is damaged, never writes into the WoW folder and never goes online.
