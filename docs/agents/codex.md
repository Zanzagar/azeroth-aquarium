# Codex on Azeroth Aquarium

Measured on this box (Atman, WSL) on 2026-12-13 with Codex CLI 0.177.4 and `gpt-6.3-astra`
(`docs/design/brief.md#decided-codex-takeover-2026-12-13`). On 2026-12-29 with 0.180.0 the guard checks passed and a session saw rules and skills;
the traps at the end were not measured again. `AGENTS.md` binds Codex as it binds every agent; this page
holds only what differs for Codex. After any Codex update, re-run `tools/codex-probe.sh` and
`tools/capped.sh tools/check-codex-guards.sh`, and re-check the traps at the end: several of them are one release's behaviour.
The research behind this page, with each claim's evidence: `~/.cache/azeroth-aquarium-scratch/session-1213/research/results.json`.

## Once per machine (done on Atman on 2026-12-13)

1. Codex CLI 0.177.4 or newer; `codex debug models` must list `gpt-6.3-astra`.
2. `~/.codex/config.toml`:
   - `model = "gpt-6.3-astra"` and `model_reasoning_effort = "ultra"` (the harness's ADR 0001, amendment 2026-10-24: Codex
     passes run at the highest effort).
   - Trust this repo by its **exact** path. A trusted parent folder does not count; untrusted, Codex ignores `.codex/`
     and starts read-only:

         [projects."/home/corey/projects/azeroth-aquarium"]
         trust_level = "trusted"

   - Trust the guard hook (or review it with `/hooks` in the TUI). `codex exec` silently skips an untrusted hook:

         [hooks.state."/home/corey/projects/azeroth-aquarium/.codex/hooks.json:pre_tool_use:0:0"]
         trusted_hash = "sha256:fc289f8204dd340443fc46cad45f5f4c9dc426018829ac3b8dbb3dfe25851852"

     The hash covers `.codex/hooks.json` only: an edit to it makes the hook "modified" and skipped until trusted again.
3. Skills: `CLAUDE_SKILLS_DIR="$HOME/.agents/skills" ~/projects/claude-harness/install.sh` links the harness's pinned
   skills where Codex reads them (never into this public repo).
4. `git config core.hooksPath .githooks` (once per clone; set in this one).
5. Check: `tools/capped.sh tools/check-codex-guards.sh` prints `all good`, and `codex debug prompt-input hi` run from the
   repo shows the AGENTS.md block, the writable roots below and 12 skills.
6. Decline Codex's offer to import Claude's settings, and do not run `/init` or `/import` here: both write instruction or
   config files. `AGENTS.md` is the one rule file.

## Starting a session

Always from the main checkout, `~/projects/azeroth-aquarium`, and work on a worktree by its path: a worktree holds its
branch's older `AGENTS.md`, `STATE.md`, handoffs and (before 2026-12-13) no `.codex/`. Do not use `--worktree`: the
project's worktrees live in `~/projects/azeroth-aquarium-wt/`.

**A. Sandboxed, the project profile:** `cd ~/projects/azeroth-aquarium && codex`. It gets `.codex/config.toml`:

- writable: the repo with its `.git` (commits and pushes run inside the sandbox), `~/projects/azeroth-aquarium-wt`,
  `~/.cache/azeroth-aquarium-scratch`, the WoW `Interface/AddOns` folder (but not the other projects' `FlightMinigames` and
  `PeggulReloaded` folders, which stay read-only), and /tmp; network on;
- denied: `~/.ssh`, `~/.aws`, `.env`, `*.pem`, `*.key`, `credentials*`, `~/.codex/auth.json`, Claude's credentials;
- read-only: `.git/config`, `.git/hooks`, `.githooks`, the commit-gate workflow, `.claude`, `.codex`, `.agents`;
- approvals `on-request`: the owner approves each command that must leave the sandbox;
- `tools/codex-probe.sh` passes every line except Windows interop.

These need an approved escalation: anything that runs a nested `codex exec` (`tools/codex-review.sh`, `codex exec review`,
a build runner), Windows interop (`tasklist.exe`, the host memory check), `tools/claude-review.sh`, and `git config`.
Never add `-s`/`--sandbox`, `--approve-for-me` or `--yolo` to a session here: each silently replaces the profile.

**B. Full access, the owner's `astra` launcher** (`~/.bashrc`): `codex -m gpt-6.3-astra`, effort ultra, the fast tier,
`-s danger-full-access -a never`. No sandbox and no approvals, the way Claude runs here with bypassPermissions. The guard
hook still runs: under these flags, in a scratch clone, it blocked `git push --force` (2026-12-13). The profile's file denies
do not apply. Everything in the probe passes.

The owner picks per session. Unattended `codex exec` runs cannot ask anyone: they reject every approval, so give them
`-c 'approval_policy="never"'` (a blocked command then fails at once) and the permissions they need up front.

## The memory cap

`tools/capped.sh` puts a command in `aquarium.slice`, one 2.5 GB cap shared by every agent. Inside Codex's sandbox it
reaches systemd over the D-Bus session bus, which works while the profile has network on. The project config sets
`CAPPED_REQUIRE=1`, so where no cap is possible (a network-off sandbox) it refuses with exit 3 instead of running uncapped;
elsewhere its WARNING means the cap is off. The kernel kills the largest process in the slice when it fills, not
necessarily the one that filled it.

At most 2 heavy processes at once (`AGENTS.md`); the pinned reviews and Electron packaging queue on
`~/.cache/azeroth-aquarium-scratch/heavy.lock`. The owner's WoW client counts as one, and it grows past 10 GB in a long
session: if it holds more than about 6 GB, ask him to restart it. The host check
`~/.cache/azeroth-aquarium-scratch/session-1210/mem/host.sh` prints Windows' committed memory (it needs interop).

## Reviews

These checks apply to both developers. When [STATE.md](../../STATE.md) assigns development to
Claude Code, use Codex only for read-only reviews. Leave research, implementation and separate
verification to Claude Code. A review never transfers development. See the
[switch decision](../design/brief.md#decided-agent-switch-2026-12-24).

1. **Individual changes.** Use `tools/codex-review.sh <worktree> <outfile> "<focus>"` for a fresh, read-only
   `gpt-6.3-astra` session at ultra. Use a unique output path. Check the process exit code first, then the exact
   final line of the answer. Only exit 0 and `Verdict: approve` count as approval. Reproduce findings as failing
   tests or reject them with evidence. Keep the review independent of the implementer's reasoning.

   **If the pinned CLI cannot start or authenticate** (owner, 2026-12-21), record the startup failure.
   An approved launch can still lack access to the saved login. Keep credentials private. For individual
   changes only, a Codex session can use the following fallback while that condition persists.
   Claude Code can hand the frozen inputs to a Codex review session for this step. The two
   reviewers must run under Codex. A usage limit leaves the review pending. Never use this
   fallback to replace an adverse verdict, exhausted quota or either pinned merge review.

   - Freeze the base commit, tracked diff, file list and contents including untracked source. Record file modes.
   - Start two independent Codex reviewers with `fork_turns="none"`, leaving the model unset. Give each the
     same full change and scope. Exclude prior reasoning and verdicts. Instruct each to write nothing. These
     reviewers inherit the parent model and permissions. Check the frozen inputs after each review.
   - Require two explicit approvals of the same unchanged files. A missing answer, a change to the inputs or
     a request for fixes blocks approval. After edits, repeat both reviews. Address any earlier findings from
     the pinned reviewer too. Keep the evidence in private scratch.
   - Then run the separate verifiers and all the usual checks. Both merge reviews below still require the
     pinned CLI. A negative verdict still needs a response.

2. **A whole branch** (a merge gate): the review sees only uncommitted changes, so review a frozen copy:

       R=~/.cache/azeroth-aquarium-scratch/review-<name>
       git worktree add --detach "$R" main
       git diff --binary main...<branch> | git -C "$R" apply --binary
       tools/codex-review.sh "$R" "$R.txt" "<focus: the whole branch>"
       git worktree remove --force "$R"

3. **Every merge gate, also Codex's built-in reviewer**, whose prompt and checklist differ from ours:
   `codex exec review -m gpt-6.3-astra -c 'model_reasoning_effort="ultra"' --ephemeral --base main` run in the branch's
   worktree. The top-level `codex review` cannot pin a model.
4. **Always, the checks no model can argue with:** the suite and luacheck, a named one-line mutation for every new
   assertion, the replay of real captures, the commit gate, and write-nothing verifiers on one claim each. On 2026-12-11
   verifiers found real defects in trees that Codex reviews had approved.
5. **Claude, only when the owner asks:** `CLAUDE_REVIEW=1 tools/claude-review.sh <worktree> <outfile> "<focus>"`.

Offline regression checks for the launcher and Claude's workflow use
`tools/capped.sh python3 -I tests/test_codex_review.py` and
`tools/capped.sh node --test tests/test_implement_slices.mjs`. Both simulate replies.

An open question for the owner: `ultra` reaches the API as reasoning effort `xhigh` plus an instruction to delegate to
subagents; `max` is the deepest single-reviewer reasoning. The reviews use `ultra` until he decides.

## Build runs (several agents)

Keep tracks file-disjoint with one agent per file. Build each slice test-first. For every added assertion, name the
one-line mutation that breaks it. Apply the individual review process above (at most 4-5 passes). After approval,
run separate write-nothing verifiers, each trying to break one claim. Only the session that started the run changes
git state and commits under each slice's trailer. Count agents started against agents returned: a slice that returns blocked or
partial, or a dead verifier, leaves the run incomplete. After each slice, snapshot the worktree's cumulative diff:

    { git diff --full-index; git ls-files --others --exclude-standard |
      while read -r f; do git diff --no-index --full-index /dev/null "$f"; done; } > <scratch>/<nn>-<slice>.cumulative.diff

After a crash or a cut-off: check that each tree is whole and green, snapshot it, and give the next agent a note of what is
done and what is left. Delete any symlink a cut-off agent left in its scratch first.

Claude runs these through its Workflow tool and `.claude/workflows/implement-slices.js`. Codex has no Workflow tool. Today:

- Run one slice at a time in the session, following the review rules above.
- Codex's own subagents (`spawn_agent`) share the session's sandbox and return free text. Keep reviews
  and verification read-only. The project config removes their model override, and the guard hook denies one.
- A verifier as its own run, read-only except its scratch folder (`V`):

      codex exec --json --ephemeral -C <worktree> -m gpt-6.3-astra -c 'approval_policy="never"' \
        -c 'default_permissions="aq_verifier"' -c 'permissions.aq_verifier.extends=":read-only"' \
        -c "permissions.aq_verifier.filesystem={\"$V\"=\"write\"}" \
        --output-schema "$V/verdict.schema.json" -o "$V/verdict.json" - < "$V/prompt.txt"

  The API takes only strict schemas: every property listed in `required`, `additionalProperties: false`, and optional
  fields typed with `null`.

**Planned for Codex-led multi-slice runs only:** `tools/codex-slices.mjs`, a port of `implement-slices` onto
`codex exec`. Its design, from the 2026-12-13 research: reuse the validation block of `.claude/workflows/implement-slices.js`
unchanged (refusals before any agent starts); do the decided-pointer preflight and the path self-check in code; run at most
two tracks; per slice, one implementer thread (`codex exec --json --output-schema`, resumed by thread id after each review);
the runner itself, outside any sandbox, runs `tools/codex-review.sh` and reads the verdict; verifiers as above; an agent
counts as dead unless it exits 0 and its output parses with the required keys. Starting point, tested against a local mock:
`~/.cache/azeroth-aquarium-scratch/session-1213/research/orchestration/proto/codex-agent.mjs`. Build it test-first, with a
loopback mock of the Responses API as its regression test, so a Codex update that changes flags, efforts or sandboxes fails
a test instead of a run.

## Pages for the owner

Claude published decision pages as claude.ai artifacts; Codex cannot. Two routes were measured, and choosing one is the
owner's call:

1. **ChatGPT Pages**, through the `pages` and `visualize` plugins already on his Codex account: a private Page (no Space, no
   parent) whose embedded widget saves his answers, which Codex reads back. The Page side works; whether the answers come
   back is unproven. Pilot it once in the TUI: its editing tools need his approval, and `codex exec` would reject them.
2. **A local HTML page** in `~/.cache/azeroth-aquarium-scratch/pages/<round>.html` that saves answers in the browser and
   has Copy and Download buttons. He opens
   `\\wsl.localhost\Ubuntu-24.04\home\corey\.cache\azeroth-aquarium-scratch\pages\<round>.html` in Edge and pastes the
   answers back. It works on this PC only. A tested example and a screenshot script:
   `~/.cache/azeroth-aquarium-scratch/session-1213/research/integrations/pw/`.

Never put the private Swords & Sandals material or extracted Blizzard art on a page.

## GitHub

Commits, pushes, pull requests and releases go through `git` and `gh` only, after `.githooks` and `tools/private-scan.sh`:
never through the GitHub plugin or an MCP server, which bypass the commit gate, the scan and the sandbox. Server-side
protection is the owner's call: ready rulesets (no force-push on any branch, no deleting `main`) are in
`~/.cache/azeroth-aquarium-scratch/session-1213/research/guards/install/github/`.

## Skills

Codex lists these by name with their descriptions: `tdd` (code that must stay correct), `verification-before-completion`
(before saying anything is done), `diagnosing-bugs`, `codebase-design`, `domain-modeling`, `research`,
`writing-for-agents`, `grilling`. `grill-me`, `grill-with-docs`, `handoff` and `wait-what` answer only to `$name`. This
project's own procedures are scripts and make targets, not skills: `tools/codex-review.sh`, `tools/private-scan.sh`,
`tools/capped.sh`, `make test`, `make lint`, `make replay`, `make deploy`.

## WoW tools: a plugin and an MCP server (the owner's choice, 2026-12-13)

Installed for both agents on Atman, pinned:

- **wow-addon-dev** 3.0.2 (JBurlison/WoWAddonAPIAgents, MIT, commit 0d58e84): 21 skills and one agent for Retail, Forever
  and Classic addons, with a version-aware API catalogue. No hooks, no MCP servers, and its agent sets no model. Claude:
  `claude plugin install wow-addon-dev@wow-addon-api-agents -s local` (this project only; about 1,900 tokens a session).
  Codex: `codex plugin marketplace add JBurlison/WoWAddonAPIAgents --ref 0d58e8409aadf48038880777c04cec17e40efd01`, then
  `codex plugin add wow-addon-dev@wow-addon-api-agents` (every Codex project).
- **hated-wow-mcp** 0.10.1 (RdyGaming, MIT), the MCP server `wow`: WoW's Lua API (Forever included), Blizzard's UI source,
  icons, Lua linting, TOC and XML checks. Claude: `claude mcp add -s local wow -- npx -y hated-wow-mcp@0.10.1`. Codex:
  `[mcp_servers.wow]` in `.codex/config.toml`. Live, Codex called its `wow_api_search` for `UnitIsAFK`.

This repo's rules come first. The plugin's workflow, testing tools and packaging advice give way to `AGENTS.md`, the
design docs and the project's own checks; the server's data is a secondary source, so stubs and IDs still trace to
ForeverAPI and the client dump. MCP servers run outside Codex's sandbox. To move a pin, change the version or commit
deliberately, as with any dependency.

## Traps (Codex 0.177.4)

- An "untrusted" entry for this repo drops `AGENTS.md` entirely; no entry keeps it but ignores `.codex/`.
- A committed `AGENTS.override.md`, even an empty one, replaces `AGENTS.md`.
- `-s`, `--approve-for-me` and `--yolo` replace the permission profile; a missing `-p <name>` profile file is ignored
  without a word.
- `codex exec` rejects every approval and skips an untrusted hook silently; an open stdin hangs it (`< /dev/null`).
- The guard rules see only a command's first words: `git push origin x --force`, a redirect, a `$(...)`, a glob or an
  `if` gets past them. The hook reads the whole text; the commit gate's CI and GitHub sit behind both.
- A nested `codex exec` cannot run inside the sandbox (it must write `~/.codex`).
- `ultra` sends `xhigh` plus delegation; `-c` overrides are deprecated but work; there is no flag for effort.
- About half a second after start, the account's plugins add their skills (pages, sites and others) to the list.
- A writable entry in a permission profile must be a folder: a file path there crashes the sandbox for every command.

## Claude and Codex on one project

- Use the [shared handoff procedure](../handoffs/README.md) on a switch, cutoff or session close.
  Read the assignment and current brief from main's `STATE.md`. Keep shared rules in `AGENTS.md`.
- Codex keeps its transcripts in `~/.codex/sessions/`; Claude in `~/.claude/projects/`. Neither is in the repo.
