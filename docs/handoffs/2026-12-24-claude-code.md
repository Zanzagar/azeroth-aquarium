# Claude Code resumes Spyglass

Codex (GPT-6), 2026-12-24, session `01a2a757-897d-72e1-8886-88fd2e37904d`.

The [owner assigned development to Claude Code](../design/brief.md#decided-agent-switch-2026-12-24).
Keep Codex for reviews. Use [the same handoff procedure](README.md) to switch back on request.
Start in the main checkout. Follow its rules and decisions even when working in a side tree.

## Next step

Read [the installation decision](../design/owner-forks.md#decided-spyglass-installation-2026-12-18)
and [the December 22 notes](2026-12-21-spyglass.md#evidence-and-next-steps).
Under `~/.cache/azeroth-aquarium-scratch/`, read `session-1222/placement-0509/RESUME.md`.
Compare its `live.after` and `residual.diff` with HEAD and `git diff --full-index --binary`
in `~/projects/azeroth-aquarium-wt/spyglass`. They matched at handoff.

Start the installation work in an isolated tree from `side/dc1-spyglass` at `75a66ce`.
First test that two installers cannot displace the first verified winner. The packaged
placement helper is inactive. Use the current contract in the private notes. The recovery
experiment remains unreviewed. Preserve the backup until verification and keep removal
read-only. **Desktop testing stays on hold.** Startup repair can still replace a file.
Keep DC1 on 2D. Both pinned merge reviews and Windows verification remain open.

## Work to preserve

- Four earlier Spyglass drafts remain unstaged in `companion/src/main/{inside,store}.js`
  and `companion/test/main/{shell,store}.test.js`. Keep these out of the installation change.
- Nine earlier documentation drafts remain local in main, including edits in `STATE.md` and
  the untracked 3D study. The separate detached `spyglass-3d` experiment stays untouched.
  Lantern remains on `side/w1-lantern` at `2e7bde5`.
- The private `session-1224/switch-01a2a757/` directory holds the new main and Spyglass
  snapshots. Run `sha256sum -c` on `main.sha256` and `spyglass.sha256` from their respective
  roots. Check status too. The older main snapshot predates the assignment change.

## Checks on the handoff

WSL-verified on this machine. Claude Code reported the WoW plugin enabled and the WoW
server connected. The Codex guard checks passed. With simulated replies, 17 Workflow
tests and 20 review launcher tests passed. The Workflow tests caught 18 deliberate changes.
A blocked review defers dependent slices and verification. The coordinator still checks the actual
review files. No live Claude build was started.

Stub-verified with 1,253 Lua passes and 743 NO-VERDICT windows across two replays.
Lint was clean on 60 files. No addon or companion changes, deployment or new client evidence.
