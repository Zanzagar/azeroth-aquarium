#!/bin/sh
# private-scan.sh: before every push of this PUBLIC repo, refresh the list of the owner's WoW account, realm and character
# names from the client's WTF folder, then count how often any of them appears in what would leave this machine: unpushed
# commits, staged and unstaged changes, and untracked files. Prints counts only, never a name or a matching line.
# Exit 0 = no match; 1 = a match (find it by length and type before calling it a false positive); 2 = nothing to check
# against; 4 = the list could not be refreshed (read-only here, e.g. a sandbox without scratch): nothing was counted.
# Agent-neutral (Claude, Codex, a human). The list stays outside the repo, mode 600.
set -eu
LIST=${WTFNAMES:-$HOME/.cache/azeroth-aquarium-scratch/session-0c2/.wtfnames}
WTF=${WTF_ACCOUNTS:-"/mnt/c/Program Files (x86)/World of Warcraft/_forever_/WTF/Account"}
cd "$(git rev-parse --show-toplevel)"

# Refresh: every folder name under WTF/Account (accounts, realms, characters), except SavedVariables and all-digit realm
# folders shorter than 4 digits, which would match any number. The list only grows; the owner makes new characters.
if [ -d "$WTF" ]; then
  python3 -I - "$WTF" "$LIST" <<'EOF' || { echo "private-scan: could not refresh $LIST (read-only here?); nothing was counted" >&2; exit 4; }
import os, stat, sys
root, path = sys.argv[1], sys.argv[2]
def folders(p):
    return [n for n in sorted(os.listdir(p)) if n != 'SavedVariables' and os.path.isdir(os.path.join(p, n))]
os.makedirs(os.path.dirname(path), exist_ok=True)
text = open(path).read() if os.path.exists(path) else ''
stored = {l for l in text.split('\n') if l}
found = []
for account in folders(root):
    found.append(account)
    for realm in folders(os.path.join(root, account)):
        found.append(realm)
        found += folders(os.path.join(root, account, realm))
new = [n for n in dict.fromkeys(found) if n not in stored and not (n.isdigit() and len(n) < 4)]
if new:
    with open(path, 'a') as f:
        if text and not text.endswith('\n'):
            f.write('\n')
        f.write(''.join(n + '\n' for n in new))
os.chmod(path, 0o600)
print(f'private-scan: list refreshed: added {len(new)}, now {len(stored) + len(new)} names')
EOF
else
  echo "private-scan: no WTF folder at $WTF; using the list as it is" >&2
fi
[ -s "$LIST" ] || { echo "private-scan: no names list at $LIST: nothing to check against" >&2; exit 2; }

count() { grep -c -F -f "$LIST" || true; }
UP=$(git rev-parse --abbrev-ref --symbolic-full-name '@{upstream}' 2>/dev/null || echo origin/main)
unpushed=$(git diff "$UP...HEAD" | count)
staged=$(git diff --cached | count)
unstaged=$(git diff | count)
untracked=$(git ls-files --others --exclude-standard -z | xargs -0 -r cat 2>/dev/null | count)
total=$((unpushed + staged + unstaged + untracked))
echo "private-scan: matches: unpushed $unpushed (vs $UP), staged $staged, unstaged $unstaged, untracked $untracked"
[ "$total" -eq 0 ] || { echo "private-scan: FOUND $total: do not push until each is explained" >&2; exit 1; }
