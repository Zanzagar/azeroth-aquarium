#!/bin/sh
# check-codex-guards.sh: prove the Codex guard files still do their job, with no model call.
#   1. .codex/rules/guards.rules loads (its own match/not_match examples pass) and each command below
#      gets the decision it should;
#   2. .codex/hooks/guard.py passes its table test;
#   3. Codex itself lists the hook and says whether it is trusted (hooks/list over `codex app-server`).
# Evidence tier: stub-verified for 1 and 2 (our expectations, Codex's own matcher); 3 is what this
# Codex install will actually load. Run it as: tools/capped.sh tools/check-codex-guards.sh
set -eu
cd "$(git rev-parse --show-toplevel)"
RULES=.codex/rules/guards.rules
fail=0

expect() {
  want=$1
  shift
  got=$(codex execpolicy check --rules "$RULES" -- "$@" |
    python3 -I -c 'import json,sys; print(json.load(sys.stdin).get("decision", "none"))') || got=ERROR
  if [ "$got" != "$want" ]; then
    echo "rules: want $want, got $got: $*" >&2
    fail=1
  fi
}

# settings.json deny -> forbidden
expect forbidden git push --force origin main
expect forbidden git push -f
expect forbidden git push --force-with-lease origin main
expect forbidden git push origin main --force
expect forbidden git push origin +main
expect forbidden git branch -D main
expect forbidden git branch -D master
expect forbidden git commit --no-verify -m msg
expect forbidden git commit -n -m msg
# settings.json ask -> prompt
expect prompt git reset --hard origin/main
expect prompt git push --delete origin side/x
expect prompt git push origin --delete side/x
expect prompt gh repo delete some-owner/some-repo
# ordinary work stays undecided (the sandbox and approval policy decide)
expect none git push origin main
expect none git commit -m msg
expect none git status
# Known gaps the hook covers instead (a prefix rule cannot see a late flag):
expect none git push origin side/x --force
expect none git commit -m msg --no-verify

python3 -I .codex/hooks/test_guard.py .codex/hooks/guard.py || fail=1

python3 -I - "$PWD" <<'PY' || fail=1
import json, select, subprocess, sys, time
cwd = sys.argv[1]
p = subprocess.Popen(["codex", "app-server"], stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                     stderr=subprocess.DEVNULL, text=True, cwd=cwd)
def send(o):
    p.stdin.write(json.dumps(o) + "\n"); p.stdin.flush()
def recv(i, t=40):
    end = time.time() + t
    while time.time() < end:
        r, _, _ = select.select([p.stdout], [], [], 1)
        if not r:
            continue
        line = p.stdout.readline()
        if not line:
            break
        try:
            m = json.loads(line)
        except ValueError:
            continue
        if m.get("id") == i:
            return m
    return {}
send({"id": 1, "method": "initialize", "params": {"clientInfo": {"name": "check-codex-guards", "version": "1"}}})
recv(1)
send({"method": "initialized"})
send({"id": 2, "method": "hooks/list", "params": {"cwds": [cwd]}})
m = recv(2)
p.terminate()
hooks = [h for e in (m.get("result") or {}).get("data", []) for h in e.get("hooks", [])]
mine = [h for h in hooks if h.get("sourcePath", "").endswith("/.codex/hooks.json") and h.get("source") == "project"]
if not mine:
    print("hooks: Codex loads NO project hook here. Is this exact path trusted in ~/.codex/config.toml "
          "([projects.\"<path>\"] trust_level = \"trusted\")?", file=sys.stderr)
    sys.exit(1)
bad = 0
for h in mine:
    print("hooks: %s %s %s" % (h["trustStatus"], h["key"], h["currentHash"]))
    if h["trustStatus"] not in ("trusted", "managed"):
        bad = 1
if bad:
    print("hooks: untrusted hooks are SKIPPED without a word in codex exec. Trust them in the TUI with /hooks, "
          "or add [hooks.state.\"<key>\"] trusted_hash = \"<hash>\" to ~/.codex/config.toml.", file=sys.stderr)
sys.exit(bad)
PY

[ "$fail" = 0 ] && echo "check-codex-guards: all good"
exit "$fail"
