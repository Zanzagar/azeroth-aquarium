"""Table test for .codex/hooks/guard.py: runs it as Codex does (JSON on stdin, tool names as Codex 0.177.4
sent them in a live run: Bash, collaborationspawn_agent). Usage: python3 -I .codex/hooks/test_guard.py"""
import json, os, subprocess, sys
HOOK = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(os.path.abspath(__file__)), "guard.py")
S = "gpt-6.3-astra"
def run(payload, env=None, raw=None):
    e = dict(os.environ); e.pop("AQUARIUM_ALLOW_SUBAGENT_MODELS", None); e.update(env or {})
    p = subprocess.run([sys.executable, "-I", HOOK], input=raw if raw is not None else json.dumps(payload),
                       capture_output=True, text=True, env=e)
    if p.returncode != 0: return "EXIT%d" % p.returncode
    if not p.stdout.strip(): return "allow"
    d = json.loads(p.stdout)
    return d["hookSpecificOutput"]["permissionDecision"]
def bash(cmd, model=S): return {"hook_event_name": "PreToolUse", "tool_name": "Bash", "model": model, "tool_input": {"command": cmd}}
def spawn(m=None, model=S, tool="spawn_agent"):
    ti = {"task_name": "t", "message": "x"}
    if m is not None: ti["model"] = m
    d = {"hook_event_name": "PreToolUse", "tool_name": tool, "tool_input": ti}
    if model is not None: d["model"] = model
    return d
D, A = "deny", "allow"
cases = [
 # force-push, any position or spelling
 (bash("git push --force origin main"), D), (bash("git push -f"), D), (bash("git push --force-with-lease origin main"), D),
 (bash("git push --force-with-lease=main origin main"), D), (bash("git push origin main --force"), D),
 (bash("git push -u origin main --force"), D), (bash("git push origin side/x --force"), D), (bash("git push -fu origin main"), D),
 (bash("git push origin +main"), D), (bash("git push origin +side/x"), D), (bash("git -C /x push --force"), D),
 (bash("git push --mirror origin"), D), (bash("cd repo && git push --force origin main 2>&1"), D),
 (bash("bash -lc 'git push --force origin main'"), D), (bash('sh -c "cd x; git push -f"'), D), (bash("eval git push --force"), D),
 (bash("if true; then git push -f; fi"), D), (bash("GIT_TRACE=1 git push --force"), D), (bash("sudo git push --force"), D),
 (bash("/usr/bin/git push --force"), D), (bash("echo $(git push --force)"), D),
 ({"tool_name": "Bash", "model": S, "tool_input": {"command": ["bash", "-lc", "git push --force"]}}, D),
 # deleting main/master
 (bash("git branch -D main"), D), (bash("git branch -D master"), D), (bash("git branch --delete --force main"), D),
 (bash("git branch -df main"), D), (bash("git -C x branch -D main"), D),
 (bash("git branch -D side/x"), A), (bash("git branch -d main"), A),
 # skipping the commit-msg hook
 (bash("git commit --no-verify -m msg"), D), (bash("git commit -n -m msg"), D), (bash("git commit -m msg --no-verify"), D),
 (bash("git commit -nm msg"), D), (bash("git commit -am msg -n"), D), (bash("git commit -anm msg"), D),
 (bash("git -c core.hooksPath=/dev/null commit -m msg"), D), (bash("git config --unset core.hooksPath"), D),
 (bash("git config core.hooksPath /tmp/x"), D), (bash("git config --local core.hooksPath ''"), D),
 (bash('git commit -m "fix: handle -n flag"'), A), (bash("git commit -mnew-feature"), A),
 (bash('git commit -m "docs; git push --force is forbidden"'), A), (bash('git commit -m "Never (git push --force)"'), A),
 (bash("git config core.hooksPath .githooks"), A), (bash("git -c core.hooksPath=.githooks commit -m x"), A),
 (bash("git commit -F msg.txt"), A), (bash("git push origin main"), A), (bash("git push"), A),
 (bash("git push -u origin side/x"), A), (bash("git status && git log --oneline -3"), A), (bash("make test"), A),
 # the ask list: the plain spelling passes (the rules then prompt); every other spelling is denied
 (bash("git reset --hard"), A), (bash("git reset --hard origin/main"), A), (bash("git reset --hard origin/main 2>&1"), D),
 (bash("git reset origin/main --hard"), D), (bash("cd x && git reset --hard"), D),
 (bash("git push origin --delete side/x"), A), (bash("git push --delete origin side/x"), A), (bash("git push -d origin side/x"), A),
 (bash("git push origin :side/x"), D), (bash("git push origin --delete side/x > /dev/null"), D),
 (bash("gh repo delete some/repo --yes"), A), (bash("gh repo delete some/repo --yes 2>&1"), D),
 (bash("GH_TOKEN=x gh repo delete some/repo"), D), (bash("gh repo view"), A),
 # the session-model floor
 (spawn("gpt-6-luna"), D), (spawn(), A), (spawn(S), A), (spawn(S, model="gpt-6.2-sol"), A),
 (spawn("gpt-6.2-sol", model="gpt-6.2-sol"), A), (spawn("gpt-6-luna", tool="Agent"), D), (spawn("gpt-6-luna", tool="collaborationspawn_agent"), D), (spawn(None, tool="collaborationspawn_agent"), A),
 (spawn("gpt-6-luna", model=None), D), (spawn(S, model=None), A),
 (bash('codex exec -m gpt-6-luna "x"'), D), (bash('codex exec -m gpt-6.3-astra "x"'), A),
 (bash("codex exec -c model=gpt-6-luna x"), D), (bash("codex review --base main"), A),
 # apply_patch and other tools pass
 ({"tool_name": "apply_patch", "model": S, "tool_input": {"command": "*** Begin Patch\n*** End Patch"}}, A),
]
fails = 0
for payload, want in cases:
    got = run(payload)
    if got != want:
        fails += 1
        print("FAIL want=%s got=%s %s" % (want, got, json.dumps(payload.get("tool_input"))))
# env escape hatch and fail-open
for label, got, want in [
    ("env allows luna", run(spawn("gpt-6-luna"), env={"AQUARIUM_ALLOW_SUBAGENT_MODELS": "gpt-6-luna"}), A),
    ("bad json", run(None, raw="{not json"), A),
    ("no tool_input", run({"tool_name": "Bash"}), A),
]:
    if got != want:
        fails += 1; print("FAIL", label, got)
print("%d cases, %d failures" % (len(cases) + 3, fails))
sys.exit(1 if fails else 0)
