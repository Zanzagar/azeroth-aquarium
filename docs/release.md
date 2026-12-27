# Releasing Azeroth Aquarium

Decision: `docs/design/brief.md#decided-release-pipeline-2026-12-01`. The release pipeline exists now in
build-only mode. The first CurseForge release waits for a readiness review against the gates below.
After that, every version release also uploads to CurseForge.

## How a release works

- `.pkgmeta` and `.github/workflows/release.yml` run the BigWigs packager, pinned at v2.7.0
  (`01e8631`), which supports WoW Forever natively.
- **Pushing a tag `vX.Y.Z`** builds the zip, publishes a GitHub Release with it, and keeps a copy as a
  workflow artifact.
  - Tags containing `alpha` or `beta` (e.g. `v0.3.0-beta1`) are marked as test builds.
  - The packager replaces `@project-version@` in the TOC and `Core/Init.lua` with the tag.
- **A manual run** (Actions, "release", Run workflow) builds the zip as an artifact and never
  uploads anything.
- **CurseForge upload switches on** only when both of these are true:
  - the TOC has `## X-Curse-Project-ID: <id>`
  - the repository secret `CF_API_KEY` exists

  Wago works the same way, with `## X-Wago-ID` and `WAGO_API_TOKEN`. Until then, tags publish to
  GitHub only.
- **Locally:** `make package` lints, tests, and builds `.release/AzerothAquarium` with the same pinned
  packager. It never uploads.
- **The first run on GitHub** was a manual one on December 26, 2026 (run 51981923719, on `24e7791`): both jobs passed, the
  companion's tests with the Lua ones included, and it kept the addon's zip (155 KB) and Spyglass's (159 MB) as artifacts
  and published nothing. The part that only a pushed tag starts has still been checked by reading alone. So the first tag
  after any change to `release.yml` should be a `-beta`/`-alpha` tag, checked end to end before any real release.

## Every release

1. `make check` is green.
2. Move the `Unreleased` entries in `CHANGELOG.md` under the new version (the changelog ships in the zip
   and becomes the release notes).
3. Run the pinned Codex review on the diff since the last tag
   (`tools/codex-review.sh <tree> <out> "<focus>"`). Fix or rebut every finding.
4. Deploy to the owner's client (`make deploy`), then smoke test:
   - it loads with no Lua errors
   - the tank opens
   - one real catch arrives in the tank
   - `/reload` keeps the data
5. Tag and push: `git tag vX.Y.Z && git push origin vX.Y.Z`. Use `-beta1` (and so on) for guild test
   builds.
6. Check the run on GitHub, and download the zip once to confirm it installs.

## Readiness gates for the first CurseForge release

The owner asserts readiness. The agent prepares the evidence for every gate and writes the verdict into
"Readiness reviews" below. Every gate needs evidence of the tier it names. `client-verified` means a
capture in `fixtures/captures/` or the owner's report.

### A. The real client (client-verified)

| Gate | Pass when |
|---|---|
| A1 Catch detection | Captures cover 2+ hours of real fishing in 3+ zones: auto-loot on and off, a pool, junk, a container, and full bags. Every looted fishing item is caught, checked against the loot receipts, and nothing from mobs, chests or bags is mistaken for a catch. |
| A2 No Lua errors | 10+ hours of play with the addon on, including combat, dungeons and zoning, show zero Azeroth Aquarium errors in BugSack/BugGrabber. |
| A3 Performance | With the tank open, the addon's `C_AddOnProfiler` recent average stays inside the budget set from the `/aquarium bench` results. The default render mode is the one the bench supports. |
| A4 Saved data | An upgrade from the previous release's real SavedVariables migrates cleanly (test with a captured file). Data from a newer version opens read-only. |
| A5 Social | `/aquarium commtest` results recorded. Tank sharing and a derby tried by 2+ guild members. Trial/Veteran accounts degrade gracefully. |

### B. The product

| Gate | Pass when |
|---|---|
| B1 Core loop | The GDD milestone that delivers the core loop (catch, tank, care, production, upgrade) is complete and client-verified. |
| B2 Dev tools off | The capture probe is off by default and debug commands sit behind `/aquarium debug`. |
| B3 Settings | Settings panel (`Settings` API), compartment or minimap button, and a way to reset the window position. |
| B4 First run | A new player at Fishing 1/75 understands what to do within the first catch: a short tutorial or tips. |
| B5 Text | All player-facing text goes through the locale table (enUS first). Item names are read at runtime. |

### C. Quality and the listing

| Gate | Pass when |
|---|---|
| C1 Checks | `make check` is green, the latest Codex review approves (or every finding is rebutted), and no blocker issue is open. |
| C2 Testers | 3+ players have used a GitHub `-beta` build for a week or more, with feedback triaged. |
| C3 Listing | README and CHANGELOG are current, plus 4+ in-game screenshots, a short description, and categories (Fishing; Collections). |

### D. CurseForge setup (the owner, once)

1. Create the project at authors.curseforge.com: World of Warcraft, name "Azeroth Aquarium", MIT,
   game version Forever. Use the README for the description, plus the screenshots.
2. Generate a CurseForge API token, and add it to the GitHub repository as the secret `CF_API_KEY`.
3. The agent adds `## X-Curse-Project-ID: <id>` to the TOC. The next version tag uploads automatically.

## Readiness reviews

(None yet. Each review is dated, lists the evidence for every gate, and ends with the owner's go or
no-go.)
