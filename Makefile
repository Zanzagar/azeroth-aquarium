# Azeroth Aquarium: build, test, lint, deploy. Run from the repo root.
LUA      := tools/lua51/bin/lua
ADDON    := AzerothAquarium
WOW      ?= /mnt/c/Program Files (x86)/World of Warcraft/_forever_
ADDONS   := $(WOW)/Interface/AddOns
SV_DIR   := $(WOW)/WTF/Account

.PHONY: all setup test lint check gen deploy captures replay package companion-test companion-page companion-smoke companion-package clean

all: check

setup:
	./tools/setup-lua.sh
	./tools/setup-luacheck.sh
	./tools/setup-foreverapi.sh

# Generated locally from the pinned ForeverAPI reference (not distributed; THIRD-PARTY-NOTICES.md).
tools/forever_globals.lua:
	./tools/setup-foreverapi.sh

$(LUA):
	./tools/setup-lua.sh

test: $(LUA) tools/forever_globals.lua
	$(LUA) tests/run.lua tests/test_*.lua

lint: tools/forever_globals.lua
	@if [ -d tools/.cache/luacheck ]; then ./tools/luacheck --no-color $(ADDON) tests; else echo "luacheck missing: make setup"; exit 1; fi

check: lint test

# Regenerate the dump-derived tables from the pinned ForeverAPI reference.
gen:
	./tools/setup-foreverapi.sh

# Copy the addon into the owner's Forever client (approved 2026-12-01). Mirrors the folder.
deploy: check
	@test -d "$(ADDONS)" || { echo "no AddOns folder at $(ADDONS)"; exit 1; }
	rm -rf "$(ADDONS)/$(ADDON).deploying"
	cp -r $(ADDON) "$(ADDONS)/$(ADDON).deploying"
	rm -rf "$(ADDONS)/$(ADDON)"
	mv "$(ADDONS)/$(ADDON).deploying" "$(ADDONS)/$(ADDON)"
	@echo "deployed to $(ADDONS)/$(ADDON) - /reload in game"

# Copy the client's SavedVariables for this addon into fixtures/captures/ (dated).
captures:
	./tools/pull-captures.sh "$(SV_DIR)"

# Replay a capture's loot windows through Adapters/Catch in the stub client and compare its verdicts with the ones
# the client recorded (tools/replay.lua): make replay FILE=fixtures/captures/<file>.lua. Exits 1 on any MISMATCH.
replay: $(LUA) tools/forever_globals.lua
	@test -n "$(FILE)" || { echo "usage: make replay FILE=<capture.lua>"; exit 2; }
	$(LUA) tools/replay.lua "$(FILE)"

# Build the release package exactly as the release workflow does (pinned BigWigs packager; no upload).
package: check
	./tools/package.sh

# The Windows companion's Node tests (companion/README.md). Kept out of `check`, so the addon's deploy gate stays
# Lua-only. LUA51 gives the cross-codec test a Lua 5.1 by absolute path, so it also runs from a worktree, where the
# gitignored tools/lua51 is absent: make LUA=<path to lua> companion-test. Like `test`, it builds the
# default Lua when that is missing: once the addon's codec exists, the cross-codec test fails without one.
# The path may hold spaces, which make takes for the end of a name. So only its first word is looked at, for whether it is relative.
IS_DEFAULT_LUA := $(filter file,$(origin LUA))
LUA_IS_FROM := $(if $(filter-out /%,$(firstword $(LUA))),$(CURDIR)/)
companion-test: $(if $(IS_DEFAULT_LUA),$(LUA))
	cd companion && npm ci --ignore-scripts --no-audit --no-fund && LUA51="$(LUA_IS_FROM)$(LUA)" npm test

# The companion's pages (asap-plan.md section 3.4): copies the addon's six pure Lua files into companion/lua/, then
# bundles the tank page and the status page into companion/out/page/, with wasmoon-lua5.1's liblua5.1.wasm. Both folders
# are gitignored. Kept out of `check`, as companion-test is.
companion-page:
	cd companion && npm ci --ignore-scripts --no-audit --no-fund && node scripts/bundle.mjs

# The companion's headless smoke (asap-plan.md section 3.8; Linux x64 only): runs the real app in a real Electron with no
# display, packed into an app.asar as the Windows app is, on a fixture save. It fails unless the tank page draws the
# fixture's two fish, every request is the app's own, Chromium itself used no network, and the app keeps its settings and
# its last good copy, under companion/out/smoke/ only. Electron's Linux build comes through @electron/get, which keeps it
# in ~/.cache/electron.
companion-smoke:
	cd companion && npm ci --ignore-scripts --no-audit --no-fund && npm run smoke

# The companion's Windows download (asap-plan.md section 3.6): builds the app, puts it into Electron for Windows, sets the
# .exe's fuses, adds README-FIRST.txt and the licences, checks the result, and zips it into
# companion/dist/AzerothAquarium-Companion-<version>-win-x64.zip. Linux builds it with no wine, in about 0.9 GB of memory;
# the helper takes x86_64-w64-mingw32-gcc-posix and the zip takes python3. Electron's Windows build comes through @electron/get, which keeps it in ~/.cache/electron.
companion-package:
	cd companion && npm ci --ignore-scripts --no-audit --no-fund && npm run package

clean:
	rm -rf dist .release
