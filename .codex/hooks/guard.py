#!/usr/bin/env python3
"""Codex PreToolUse guard for Azeroth Aquarium. Install as <repo>/.codex/hooks/guard.py.

Codex runs it before a tool call (wired in .codex/hooks.json) and passes the call as JSON on stdin.
It denies two kinds of call; everything else passes untouched.

1. Shell commands (Bash / exec_command) that .claude/settings.json denies, in any position the text shows:
   force-push (--force, -f, --force-with-lease[=..], --mirror, a +refspec), deleting main or master, and
   skipping the commit-msg hook (--no-verify, an -n in a short-flag cluster, or moving core.hooksPath off
   .githooks). The execpolicy rules (.codex/rules/guards.rules) see only the first words of a plain
   command; this reads the whole text, including `bash -c '...'` and `eval` bodies.
   The settings.json "ask" list (git reset --hard, deleting a remote branch, gh repo delete) cannot be
   asked from a hook (Codex hooks have no "ask" yet). The hook lets the one plain spelling through, which
   the rules turn into a prompt, and denies every other spelling with a pointer to the plain one.
2. spawn_agent calls, and `codex` runs started from the shell, that name a model other than the
   session's (AGENTS.md, Multi-agent runs: no subagent runs a cheaper model than its session's own unless
   the owner asks). When he asks, he starts the session with AQUARIUM_ALLOW_SUBAGENT_MODELS=<model>[,...]
   in its environment.

It FAILS OPEN: input it cannot read exits 0 with no decision, so a broken hook never stops work, and it
never prints an allow. It is a guardrail, not a wall: a script file, an alias or a variable holding the
command still hides it from any text check. The sandbox, the grill-gate CI and GitHub sit behind it.
"""
import json
import os
import re
import shlex
import sys

GIT_GLOBAL_OPTS_WITH_VALUE = {"-C", "-c", "--git-dir", "--work-tree", "--namespace", "--exec-path",
                              "--super-prefix", "--config-env", "--attr-source"}
COMMIT_OPTS_WITH_VALUE = {"-m", "--message", "-F", "--file", "-C", "--reuse-message", "-c",
                          "--reedit-message", "-t", "--template", "--author", "--date", "--cleanup",
                          "--fixup", "--squash", "--trailer", "--pathspec-from-file"}
COMMIT_SHORT_WITH_VALUE = set("mFCct")  # -mfix: the rest of the cluster is the value
SHELLS = {"bash", "sh", "zsh", "dash", "ksh"}
WRAPPERS = {"sudo", "env", "command", "nohup", "time", "exec", "builtin", "nice", "xargs"}
CONTROL_WORDS = {"if", "then", "else", "elif", "fi", "for", "while", "until", "do", "done", "case", "esac",
                 "function", "select"}
SHORT_CLUSTER = re.compile(r"^-[A-Za-z]+$")

FORCE_REASON = ("Never force-push or rewrite pushed history; fix a goof with git revert "
                "(AGENTS.md, Git; .claude/settings.json denies it).")
BRANCH_REASON = "Never delete main or master (.claude/settings.json denies it)."
NOVERIFY_REASON = ("Never skip the grill-gate commit-msg hook (--no-verify, -n, or moving core.hooksPath off "
                   ".githooks): every commit needs a Decided: or Fix:/Docs:/Chore:/Test: trailer (AGENTS.md, Git).")
ASK_REASON = ("This needs the owner's go ({what}). Run it as one plain command spelled `{plain}`, with no "
              "redirect, variable, $(...), glob or chained command, so Codex asks him; or ask him in chat first.")
MODEL_REASON = ("No subagent runs a cheaper model than its session's own unless the owner asks (AGENTS.md, "
                "Multi-agent runs). Session model: {session}; requested: {wanted}. Remove the model override so "
                "the agent inherits the session model; if usage is tight, put the trade-off to the owner.")


class Deny(Exception):
    pass


def split_segments(command):
    """Split shell text at unquoted ; & | ( ) newline, $( and backticks. Returns (segments, plain), where
    plain is False when the text uses a shell feature that stops Codex checking it against its rules."""
    segs, cur, quote, plain, i = [], [], None, True, 0
    while i < len(command):
        c = command[i]
        if quote == "'":
            cur.append(c)
            if c == "'":
                quote = None
        elif quote == '"':
            cur.append(c)
            if c == "\\" and i + 1 < len(command):
                cur.append(command[i + 1])
                i += 1
            elif c == '"':
                quote = None
            elif c in "$`":
                plain = False
        elif c in "'\"":
            quote = c
            cur.append(c)
        elif c == "\\" and i + 1 < len(command):
            cur.append(command[i:i + 2])
            i += 1
        elif c in ";&|()\n`" or (c == "$" and command[i + 1:i + 2] == "("):
            if c in "()`$\n" or (c == "&" and command[i + 1:i + 2] != "&" and command[i - 1:i] != "&"):
                if c != "\n":
                    plain = False
            segs.append("".join(cur))
            cur = []
        else:
            if c in "$<>*?[]{}":
                plain = False
            cur.append(c)
        i += 1
    segs.append("".join(cur))
    return [s for s in segs if s.strip()], plain


def words(segment):
    try:
        return shlex.split(segment, comments=False, posix=True)
    except ValueError:
        return segment.split()


def strip_prefix(toks):
    """Drop VAR=value assignments and wrappers (sudo, env, nohup, ...) before the program word."""
    i, assigned = 0, False
    while i < len(toks):
        t = toks[i]
        if re.match(r"^[A-Za-z_][A-Za-z0-9_]*=", t):
            i, assigned = i + 1, True
        elif os.path.basename(t) in WRAPPERS:
            i += 1
            while i < len(toks) and toks[i].startswith("-"):
                i += 1
        else:
            break
    return toks[i:], assigned


def hookspath_bad(value):
    return value.strip().rstrip("/") not in (".githooks", "./.githooks")


def check_git(toks, plain):
    i, gopts = 1, []
    while i < len(toks) and toks[i].startswith("-"):
        t = toks[i]
        if t in GIT_GLOBAL_OPTS_WITH_VALUE and i + 1 < len(toks):
            gopts.append((t, toks[i + 1]))
            i += 2
        else:
            gopts.append((t.split("=", 1)[0], t.split("=", 1)[1] if "=" in t else ""))
            i += 1
    for opt, val in gopts:
        if opt == "-c" and val.lower().startswith("core.hookspath=") and hookspath_bad(val.split("=", 1)[1]):
            raise Deny(NOVERIFY_REASON)
        if opt == "--config-env" and val.lower().startswith("core.hookspath="):
            raise Deny(NOVERIFY_REASON)
    if i >= len(toks):
        return
    sub, args = toks[i], toks[i + 1:]
    canonical_start = i == 1  # no global options: `git <sub> ...`
    if sub == "push":
        refs = [a for a in args if not a.startswith("-")]
        for a in args:
            if a in ("--force", "-f", "--mirror") or a.startswith("--force-with-lease") \
                    or (SHORT_CLUSTER.match(a) and "f" in a[1:]):
                raise Deny(FORCE_REASON)
        if any(r.startswith("+") for r in refs[1:]):
            raise Deny(FORCE_REASON)
        deleting = any(a in ("--delete", "-d") or (SHORT_CLUSTER.match(a) and "d" in a[1:]) for a in args) \
            or any(r.startswith(":") and len(r) > 1 for r in refs[1:])
        if deleting:
            ok = plain and canonical_start and (args[:1] in (["--delete"], ["-d"]) or
                                                (args[:1] in (["origin"], ["archive"]) and
                                                 args[1:2] in (["--delete"], ["-d"])))
            if not ok:
                raise Deny(ASK_REASON.format(what="deleting a remote branch",
                                             plain="git push origin --delete <branch>"))
    elif sub == "branch":
        targets = {a for a in args if not a.startswith("-")}
        flags = [a for a in args if a.startswith("-")]
        force_delete = "-D" in flags or ("--delete" in flags and ("--force" in flags or "-f" in flags)) \
            or any(SHORT_CLUSTER.match(a) and "d" in a and "f" in a for a in flags)
        if force_delete and targets & {"main", "master"}:
            raise Deny(BRANCH_REASON)
    elif sub == "commit":
        j = 0
        while j < len(args):
            a = args[j]
            if a == "--no-verify":
                raise Deny(NOVERIFY_REASON)
            if a in COMMIT_OPTS_WITH_VALUE:
                j += 2
                continue
            if SHORT_CLUSTER.match(a):
                for ch in a[1:]:
                    if ch == "n":
                        raise Deny(NOVERIFY_REASON)
                    if ch in COMMIT_SHORT_WITH_VALUE:
                        break
                if a[-1] in COMMIT_SHORT_WITH_VALUE:
                    j += 2  # -m <msg>, -am <msg>: skip the value word
                    continue
            j += 1
    elif sub == "config":
        low = [a.lower() for a in args]
        if "core.hookspath" in low:
            k = low.index("core.hookspath")
            unsetting = any(a in ("--unset", "--unset-all", "unset") for a in low[:k])
            newval = args[k + 1] if k + 1 < len(args) else None
            if unsetting or (newval is not None and hookspath_bad(newval)):
                raise Deny(NOVERIFY_REASON)
    elif sub == "reset" and "--hard" in args:
        if not (plain and canonical_start and args[:1] == ["--hard"]):
            raise Deny(ASK_REASON.format(what="git reset --hard throws away uncommitted work",
                                         plain="git reset --hard <ref>"))


# The project's own model is never "cheaper" (docs/design/brief.md#decided-codex-takeover-2026-12-13).
PROJECT_MODEL = "gpt-6.3-astra"


def allowed_models(session_model):
    extra = os.environ.get("AQUARIUM_ALLOW_SUBAGENT_MODELS", "")
    allowed = {m.strip() for m in extra.split(",") if m.strip()}
    allowed.add(PROJECT_MODEL)
    if session_model:
        allowed.add(session_model)
    return allowed


def check_codex(toks, session_model):
    allowed = allowed_models(session_model)
    for i, t in enumerate(toks):
        wanted = None
        if t in ("-m", "--model") and i + 1 < len(toks):
            wanted = toks[i + 1]
        elif t.startswith("--model="):
            wanted = t.split("=", 1)[1]
        elif t in ("-c", "--config") and i + 1 < len(toks) and re.match(r"^model\s*=", toks[i + 1]):
            wanted = toks[i + 1].split("=", 1)[1].strip().strip("'\"")
        if wanted and wanted not in allowed:
            raise Deny(MODEL_REASON.format(session=session_model or "unknown", wanted=wanted))


def check_shell(command, session_model, depth=0):
    if depth > 3:
        return
    segs, plain = split_segments(command)
    if len(segs) > 1:
        plain_single = False  # a chain: the canonical ask spellings must stand alone
    else:
        plain_single = plain
    for seg in segs:
        toks, assigned = strip_prefix(words(seg))
        if not toks:
            continue
        prog = os.path.basename(toks[0])
        seg_plain = plain_single and not assigned and prog not in CONTROL_WORDS
        if prog in CONTROL_WORDS and len(toks) > 1:  # `if git push -f; then` / `do git commit -n`
            toks, prog, seg_plain = toks[1:], os.path.basename(toks[1]), False
        if prog == "git":
            check_git(toks, seg_plain)
        elif prog == "gh" and toks[1:3] == ["repo", "delete"]:
            if not (seg_plain and toks[0] == "gh"):
                raise Deny(ASK_REASON.format(what="deleting a GitHub repository", plain="gh repo delete <repo>"))
        elif prog == "codex":
            check_codex(toks, session_model)
        elif prog in SHELLS:
            for k, t in enumerate(toks[1:], 1):
                if re.match(r"^-[a-z]*c[a-z]*$", t) and k + 1 < len(toks):
                    check_shell(toks[k + 1], session_model, depth + 1)
                    break
        elif prog == "eval":
            check_shell(" ".join(toks[1:]), session_model, depth + 1)


def decide(call):
    tool = str(call.get("tool_name") or "")
    tin = call.get("tool_input") if isinstance(call.get("tool_input"), dict) else {}
    session_model = call.get("model") if isinstance(call.get("model"), str) and call.get("model") else None
    if tool in ("spawn_agent", "Agent") or tool.endswith("spawn_agent"):
        wanted = tin.get("model")
        if isinstance(wanted, str) and wanted.strip() and wanted.strip() not in allowed_models(session_model):
            raise Deny(MODEL_REASON.format(session=session_model or "unknown", wanted=wanted.strip()))
        return
    command = tin.get("command", tin.get("cmd"))
    if isinstance(command, list):
        command = " ".join(shlex.quote(str(w)) for w in command)
    if isinstance(command, str):
        check_shell(command, session_model)


def main():
    try:
        call = json.load(sys.stdin)
    except Exception as e:  # noqa: BLE001
        sys.stderr.write("aquarium guard: unreadable input (%s); allowing\n" % e)
        return
    try:
        decide(call)
    except Deny as d:
        sys.stdout.write(json.dumps({"hookSpecificOutput": {
            "hookEventName": "PreToolUse", "permissionDecision": "deny", "permissionDecisionReason": str(d)}}))
    except Exception as e:  # noqa: BLE001  fail open
        sys.stderr.write("aquarium guard: could not decide (%s); allowing\n" % e)


if __name__ == "__main__":
    main()
    sys.exit(0)
