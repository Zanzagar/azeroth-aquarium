# Spyglass ran on Windows for the first time

Claude Code (Opus 5.6), 2026-12-25, session `3e6a928e-83d7-41bd-b001-e4791ea75dee`.
It continues [the one-call screensaver brief](2026-12-24-one-call-screensaver.md).

## What ran

Two builds of `1cd28b2` that differ only in their version number, on the owner's PC with WoW closed:
Windows 11, NTFS, two 2560 x 1440 displays, one of them at negative coordinates. The app ran in its
own folder with its own data folder. The owner started it and saw the tank, Status and the
screensaver. The owner then [allowed looking at and controlling the screen](../design/owner-forks.md#decided-desktop-view-2026-12-25),
so Claude Code did the remaining steps and read the windows itself.

## What works on Windows

- **The packaged helper loads** in `AzerothAquarium.exe` and in `Azeroth Aquarium.scr`.
- **Use as screensaver** made the `.scr` as a second name of the program. Windows' dialog opened with
  it chosen, and Apply stored the wait.
- **Preview** covered both displays: the message on the primary one, plain night water on the other.
  A key ended it within half a second. One of three previews ended before it could be captured,
  probably because the mouse moved.
- **Settings** opened from the dialog runs as the `.scr`, and its button works.
- **A real update.** With the old program renamed and the new build copied over the folder, the next
  start replaced the `.scr` by itself. It then shared one file with the new program, the old program
  was a separate file, no `.previous` was left and the selection was unchanged.
- **Remove** gave the right answer in all three states: selected, not selected and deleted. Windows
  stores the selection with short folder names, and once in quotes after Apply. Remove was asked
  with the unquoted form only.
- **The gold fish menu** near the clock works, and Quit ended every process.
- The PC was put back: wait 1 minute, no screensaver, no test files. Choosing (None) removed the
  `SCRNSAVE.EXE` entry, which was there but empty before.

## What does not work

**Settings are never saved on Windows.** Every save failed with `EINVAL`, 21 times in three starts.
Status said so correctly and the tank kept working. `store.js` opens its temporary file with
`O_WRONLY | O_TRUNC`. A separate test with Windows Node 24 gave `EINVAL` for that and for
`O_RDWR | O_TRUNC`. Opening with `r+` and then truncating works, and still refuses to create a
missing file. The Linux tests could not see it.

## Later the same day

Builds of `42e8e19`, driven by a script that touches only Spyglass and Windows' screensaver dialog.

- **Settings are saved.** Three saves in a row, no error, no lock left, and the choice was in the file
  after a restart. The fault above is repaired.
- **A tank with fish**: a sample save in the test's own folder showed its two fish. The viewer used
  1.3 % of the processor, about 2.4 % of the graphics card and 316 MB with that tank in 2D.
- **A quoted selection.** After Apply, Windows stores our path in double quotes, and Remove refused it.
  `20a61db` accepts one enclosing pair. That repair is WSL-verified only.
- **The screensaver did not start by itself once the path was in quotes**, in 0 of 4 runs. Without
  quotes it started after 59 to 63 seconds of a 60-second wait, in 4 of 4. A copy of Windows' own
  Mystify behaved the same way: started without quotes, never with them. So this Windows version
  (build 26300) does not start a quoted path. It quotes a path that still has a space after its folders
  were shortened, and a hard link has no short name. The file therefore becomes `AzerothAquarium.scr`.
- One earlier result pointed the other way and was a fault of the test: a stray space after the path
  made Windows drop the selection.
- While it runs by itself, the screensaver is on a desktop of its own. Another program cannot see its
  windows or send it a key there.
- With "Do not take focus" on, or after a recent mouse click elsewhere, Status can open behind other
  windows. Opening it from the gold fish menu always brought it forward.

## Not tested

Remove with a quoted selection, the new file name in the packaged app, a real key ending the
self-started screensaver, its CPU, GPU and memory use, the download warning and a synced folder. The
rest of the [desktop checklist](../design/asap-plan.md) §3.8 is open too.

## Next step

1. Give the screensaver file a name without a space on `side/dc1-spyglass`. Done there already: the
   settings save with the four minor points (`42e8e19`), the lock and drive cases (`35524f2`) and the
   quoted selection (`20a61db`).
2. Repeat the test on Windows once that is approved. The owner
   [allowed it](../design/owner-forks.md#decided-overnight-build-2026-12-25), with one start of the
   screensaver by itself. After it, desktop testing is on hold again.
3. [Moonbell HD](../design/owner-forks.md#decided-spyglass-moonbell-hd-2026-12-25) for the desktop
   tank, as the first part of DC2. DC1 finishes in 2D.
4. Automatic selection, lock cleanup and the last-good cache, as the earlier brief lists them.

The four earlier Spyglass drafts and the nine documentation drafts in main are still pending and
uncommitted. Private notes, the run's logs and pictures are in `session-1224/claude-install/desk/`
under the project's scratch folder. They can hold account names: never copy them here.
