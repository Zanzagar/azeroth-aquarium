# Azeroth Aquarium: build, test, lint, deploy. Run from the repo root.
LUA      := tools/lua51/bin/lua
ADDON    := AzerothAquarium
WOW      ?= /mnt/c/Program Files (x86)/World of Warcraft/_forever_
ADDONS   := $(WOW)/Interface/AddOns
SV_DIR   := $(WOW)/WTF/Account

.PHONY: all setup test lint check gen deploy captures replay package clean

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

clean:
	rm -rf dist .release
