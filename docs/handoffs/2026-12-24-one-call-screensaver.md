# One call makes or replaces the Spyglass screensaver

Claude Code (Opus 5.6), 2026-12-24, session `7678bdcc-1767-47c6-9e88-013ff9586777`.
It continues [the December 24 brief](2026-12-24-claude-code.md).

## What changed

On `side/dc1-spyglass`, `10cab5d` puts the packaged Windows helper to work. `1cd28b2` corrects it
after a first [measurement on Windows](#measured-on-windows-on-december-25).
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

## Measured on Windows on December 25

The owner allowed a small test with throwaway files on their PC. It ran the helper's own code in a
separate test program, in a new temporary folder that was deleted afterwards. It did not install or
start Spyglass and did not touch the screensaver setting. Windows 11 build 26300, NTFS.

- **One assumption was wrong.** An open handle keeps others from deleting or moving only the name it
  was opened by, not the file's other names. For an instant of an update another program could take
  the new `.scr` away just before the older file was deleted. `1cd28b2` holds the new `.scr` by its own
  name until then. The simulated NTFS now follows the measured rule.
- **Confirmed.** A file renamed to a name just left takes that name's old creation time. A link does
  not. A running program cannot be opened for writing. Its second name can be deleted, its last
  cannot. Reading by name, as Node does, gives the same marks as an open handle.
- **Not as documented.** A rename's change time was visible at once, before the handle closed.
- 50 of 50 checks passed with the fix, among them 40 rounds of two real processes at once.

## NTFS only

The copy for disks without hard links is gone ([plan](../design/asap-plan.md#supported-disks-2026-12-24)).
The screensaver needs an NTFS drive. A folder that OneDrive keeps in sync may refuse the link too.
Status and both guides say so. The [owner accepted this](../design/owner-forks.md#decided-spyglass-windows-run-2026-12-25)
on December 25 with the three known cases named.

## Evidence

**WSL-verified** with simulated Windows calls. 1,006 Node passes, 1,048 with the four
pending edits, zero skips. The tests caught 163 named mutations. The Linux Electron smoke drew two
fish. The Windows x64 zip was built, and its helper matched a separate build byte for byte.
`1cd28b2` passes the same 1,006 tests, with 166 mutations caught.

Every interleaving of two copies was searched on this code, driving the real helper source and
JavaScript, with one failing call or another program in between. No file was lost and no finished
installation displaced, unless another program swapped the file after the last look. The same search
finds a planted loss. Three copies were searched on an earlier revision only. For `1cd28b2` the search
uses the measured rule. It finds the loss in `10cab5d` and none in the fix.

**Stub-verified** with 1,253 Lua passes. Both capture replays are unchanged with 743 NO-VERDICT
windows. Spyglass itself has not run on Windows, and there was no Forever client run. No deployment
or release.

**Pinned Codex review: approve**, on the tenth run and on exactly the committed files. The first run
gave no verdict: the service stopped it with an automated security flag, and a plain description of
the feature avoided that. Eight runs asked for changes. `1cd28b2` was approved on its first run.
Both pinned merge reviews are still required.

## Next step

**First, the guided run on the owner's PC.** The owner closed WoW on December 25 and is ready. Follow
`desk/RUNBOOK.md` in the private scratch folder named below, from step A: check that 5 GB of memory
is free, run `desk/build`, then send the owner one step at a time and check the files in between.
Nothing has been built or started yet. Their screensaver wait is 1 minute, so they set it to 60 first.

Then the small change:

Fix the four minor points the last approving review left, each with a failing test
first, as one small change.

1. `install.js`: check the WoW folder again after the last asynchronous step, before the final look.
2. `test/native`: let the simulated interference reach the moment at which the older file's handle
   closes, or assert there that the new `.scr` is still held.
3. `test/native/windows.h`: its header still says that nothing was measured on Windows.
4. A folder at the `.previous` name must not be called a possible earlier screensaver.

After that, continue with automatic selection. The owner allowed a guided first run on their PC, which
needs WoW closed: Windows had 0.2 GB of memory left with it open. The private `desk/RUNBOOK.md`
beside the notes has the steps. These Windows checks remain. The last needs a separate yes:

1. The helper loads in the packaged app under both program names.
2. The Windows dialog opens with the new screensaver, and one real update keeps it selected.
3. A folder that OneDrive keeps in sync.

**Desktop testing stays on hold.** The four earlier Spyglass drafts and the nine documentation drafts
in main are still pending and uncommitted. `shell.test.js` was merged with this change and passes.
This session's lines in `STATE.md`, the map and the plan were committed without those drafts.
Automatic selection, lock cleanup and the last-good cache remain as the earlier brief lists them.
Private notes are in `session-1224/claude-install/RESUME.md` under the project's scratch folder.
