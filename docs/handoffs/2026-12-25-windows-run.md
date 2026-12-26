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

## The full run with the new file name

Two builds of `4174403`, the same script, everything in one go. **All checks passed**: three saves, the
choice after a restart, the two fish of the sample save, Remove while selected after Apply, the start by
itself, the automatic replacement after an update, and the restored settings.

- After Apply the path stood without quotes, and the screensaver started 59 seconds into the
  60-second wait.
- With the viewer open too, the screensaver on two 2560 x 1440 displays brought both together to 2.6 %
  of the processor, 10 % of the graphics card and 675 MB (27 seconds, 2D tank). The viewer alone used
  0.9 %, 2.3 % and 320 MB (41 seconds).

## Moonbell, December 26 at 05:12

One build of `480c511` (DC2 with DC1's last pieces merged in), started by a script after the owner had been away for
ten minutes with WoW closed, under [the rules of the earlier runs](../design/owner-forks.md#decided-moonbell-run-2026-12-25).
A sample save of twelve different fish. **All checks passed**, and everything was cleaned up.

| Measured | Processor | Graphics card, average and peak | Memory |
|---|---|---|---|
| 2D in a window of 946 x 593 (42 s) | 1.2 % | 3.4 %, 3.9 % | 323 MB |
| Moonbell in that window (42 s) | 2.1 % | 7.9 %, 11.5 % | 354 MB |
| Moonbell as the screensaver on 2560 x 1440, plain water on the other display (28 s) | 1.9 % | 5.6 %, 7.7 % | 323 MB |

- Moonbell drew all twelve fish, the slowness guard never fired, and the choice was saved both ways.
- The screensaver covered both displays, ended within a second of a key, and started by itself after 59 seconds.
- **The settings lock held up:** ended by force right after a change, three times, the next change was stored at once each
  time. `settings.lock` was one empty file, and no draft or old lock folder was left.
- The owner's displays are not level: the second one lies at -2560, 294.
- Some of our builds ran beside it. It has not been measured next to a running WoW.

## Not tested

A real key ending the self-started screensaver (it was ended from outside), ten-minute measurements,
the behaviour beside a running WoW, the download warning, a synced folder, and a folder with a space
on a drive without short names. The rest of the [desktop checklist](../design/asap-plan.md) §3.8 is
open too.

## Next step

1. Done on `side/dc1-spyglass`: the settings save with the four minor points (`42e8e19`), the lock and
   drive cases (`35524f2`), the quoted selection (`20a61db`) and the file name without a space (`4174403`).
2. The [allowed repeat](../design/owner-forks.md#decided-overnight-build-2026-12-25) on Windows is done.
   Moonbell's run of December 26 is done too. **Desktop testing is on hold again** until the owner allows the next run.
3. [Moonbell HD](../design/owner-forks.md#decided-spyglass-moonbell-hd-2026-12-25) for the desktop
   tank, as the first part of DC2. DC1 finishes in 2D.
4. Automatic selection, lock cleanup and the last-good cache, as the earlier brief lists them.

The four earlier Spyglass drafts and the nine documentation drafts in main are still pending and
uncommitted. Private notes, the run's logs and pictures are in `session-1224/claude-install/desk/`
under the project's scratch folder. They can hold account names: never copy them here.
