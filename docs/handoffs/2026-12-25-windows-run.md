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

## Not tested

The start after the wait time, the quoted selection in Remove, the download warning, a synced folder,
a tank with fish, and CPU, GPU and memory use. The rest of the
[desktop checklist](../design/asap-plan.md) §3.8 is open too.

## Next step

1. One small change on `side/dc1-spyglass`, each point with a failing test first: the settings save
   above and the four minor points in the [earlier brief](2026-12-24-one-call-screensaver.md#next-step).
   Then a pinned review.
2. Repeat the test on Windows once that is approved. The owner
   [allowed it](../design/owner-forks.md#decided-overnight-build-2026-12-25), with one start of the
   screensaver by itself. After it, desktop testing is on hold again.
3. [Moonbell HD](../design/owner-forks.md#decided-spyglass-moonbell-hd-2026-12-25) for the desktop
   tank, as the first part of DC2. DC1 finishes in 2D.
4. Automatic selection, lock cleanup and the last-good cache, as the earlier brief lists them.

The four earlier Spyglass drafts and the nine documentation drafts in main are still pending and
uncommitted. Private notes, the run's logs and pictures are in `session-1224/claude-install/desk/`
under the project's scratch folder. They can hold account names: never copy them here.
