# One call makes or replaces the Spyglass screensaver

Claude Code (Opus 5.6), 2026-12-24, session `7678bdcc-1767-47c6-9e88-013ff9586777`.
It continues [the December 24 brief](2026-12-24-claude-code.md).

## What changed

On `side/dc1-spyglass`, `10cab5d` puts the packaged Windows helper to work.
It follows [the installation decision](../design/owner-forks.md#decided-spyglass-installation-2026-12-18).

- **The race was real.** On `75a66ce` a second installer displaced a first, verified one at every
  write it made, in two real processes. Both players were told it had worked.
- **The packaged helper could not have fixed it.** It passed file receipts from one call to the next.
  NTFS settles a rename's change time only as the handle closes, and gives a file arriving at a name
  used seconds ago that name's old creation time (MS-FSA note 187, KB 172190). By those rules nearly
  every update would have stopped with a kept backup, some with no screensaver left. The simulated
  Windows in the tests assumed the opposite.
- **Now it is one call.** The helper has three verbs. `make` links the app to the `.scr` name if
  nobody has it. `replace` first moves the older file to `Azeroth Aquarium.scr.previous`, then
  links, reads the new file to its end, and only then deletes the older one or puts it back.
  `check` looks at one that is there. Both files stay open from the first change to the last.
  `install.js` writes nothing itself.
- **Two copies.** The first finished installation stays. The other gets the dialog for the same file
  or is told to try again. A first link is never taken back: another copy may have relied on it.
  Nothing is offered to Windows while another copy may still undo it.
- **Remove** stays read-only. It waits while another copy may be at work, keeps its first reading
  of the file across retries, and takes its advice back when the file changes.
- **Status** has words for each result and a note about a leftover `.previous`, chosen by what is
  beside it. Status opens by itself at a start that finds the older file and no screensaver.
- **Settings opened from an older `.scr`** no longer try to replace the program they run from.
- **Both guides** now say to rename the old `.exe` before copying an update over it. The
  screensaver can be the same file, so an interrupted copy could damage both.

## A default to confirm

The copy for disks without hard links is gone ([plan](../design/asap-plan.md#supported-disks-2026-12-24)).
The screensaver needs an NTFS drive. A folder that OneDrive keeps in sync may refuse the link too.
Status and both guides say so. The owner has not decided this.

## Evidence

**WSL-verified** with simulated Windows calls. 1,006 Node passes, 1,048 with the four
pending edits, zero skips. The tests caught 163 named mutations. The Linux Electron smoke drew two
fish. The Windows x64 zip was built, and its helper matched a separate build byte for byte.

Every interleaving of two copies was searched on this code, driving the real helper source and
JavaScript, with one failing call or another program in between. No file was lost and no finished
installation displaced, unless another program swapped the file after the last look. The same search
finds a planted loss. Three copies were searched on an earlier revision only.

**Stub-verified** with 1,253 Lua passes. Both capture replays are unchanged with 743 NO-VERDICT
windows. No Windows loading, NTFS or Forever client run. No deployment or release.

**Pinned Codex review: approve**, on the tenth run and on exactly the committed files. The first run
gave no verdict: the service stopped it with an automated security flag, and a plain description of
the feature avoided that. Eight runs asked for changes. Both pinned merge reviews are still required.

## Next step

Fix the four minor points the approving review left, each with a failing test first, as one small change.

1. `install.js`: an app inside the WoW folder can still open the dialog for a `.scr` that is
   already there and current. Refuse an explicit installation. Startup may skip a current file.
2. The note beside a kept file suggests **Use as screensaver** just to check the current one. That
   can change the Windows selection. Suggest it only to a player who wants this screensaver.
3. `folder` with a kept file sends the player to a fresh folder and back to this one. Give it one way.
4. `restored` can repeat where Windows refuses links. Name `%LOCALAPPDATA%\Programs`, and say that
   the older screensaver was put back.

After that, continue with automatic selection. Once the owner lifts the desktop hold, run these
on scratch files in a scratch NTFS folder before any real installation. No source settles them.

1. The helper loads in the packaged app under both program names.
2. One update and one first installation, with creation and change times read before and after.
3. The older `.scr` running, read-only, and held by another program.
4. Deleting the second name of a running program, and a folder kept in sync by OneDrive.

**Desktop testing stays on hold.** The four earlier Spyglass drafts and the nine documentation drafts
in main are still pending and uncommitted. `shell.test.js` was merged with this change and passes.
This session's lines in `STATE.md`, the map and the plan were committed without those drafts.
Automatic selection, lock cleanup and the last-good cache remain as the earlier brief lists them.
Private notes are in `session-1224/claude-install/RESUME.md` under the project's scratch folder.
