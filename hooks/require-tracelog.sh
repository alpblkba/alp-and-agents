#!/bin/bash
# Stop hook for rules 3 and 4: when this turn changed a file outside private/tracelog/, the agent cannot stop until private/tracelog/<agent>/ holds a well-formed entry newer than the turn start. It also blocks when the turn changed a .gitignore or wrote under private/tracelog/alp/. Usage: require-tracelog.sh <agent>.

. "$(dirname "$0")/lib.sh"
ALP_AGENT="${1:-${ALP_AGENT:-claude}}"
alp_read_payload
alp_have_parser || exit 0
root="$(alp_repo_root "$(alp_cwd)")" || exit 0
alp_governed "$root" || exit 0
ALP_ROOT="$root"

marker="$(alp_turn_marker "$root")"
[ $? -eq 2 ] && exit 0
[ -n "$marker" ] || exit 0

changed="$(alp_turn_changed "$root" | grep -v '^private/tracelog/')"

ignores="$(printf '%s\n' "$changed" | grep -E '(^|/)\.gitignore$')"
if [ -n "$ignores" ]; then
  alp_block_stop "rule 3: this turn changed $(printf '%s' "$ignores" | tr '\n' ' ')and agents never edit .gitignore. Restore it to its state before the turn by editing it back, without git restore or git checkout, then finish."
fi

if [ -d "$root/private/tracelog/alp" ]; then
  alp_touched="$(find "$root/private/tracelog/alp" \( -newer "$marker" -o -cnewer "$marker" \) -print 2>/dev/null | head -5)"
  if [ -n "$alp_touched" ]; then
    alp_block_stop "rule 4: this turn wrote under private/tracelog/alp/, which holds Alp's own notes. Undo that change, then finish."
  fi
fi

[ -n "$changed" ] || exit 0

dir="$root/private/tracelog/$ALP_AGENT"
entries="$(find "$dir" -type f -name '*.md' -newer "$marker" 2>/dev/null)"
count="$(printf '%s\n' "$changed" | grep -c .)"
list="$(printf '%s\n' "$changed" | head -10 | tr '\n' ' ')"

if [ -z "$entries" ]; then
  alp_block_stop "rule 4: this turn changed $count file(s) ($list) and private/tracelog/$ALP_AGENT/ has no entry from this turn. Write private/tracelog/$ALP_AGENT/$(date +%Y-%m-%dT%H-%M-%S)_<slug>.md following style/STYLE.md: the result first, the reason for each non-routine step, what was not done, and the git status --short and git diff output you judge important. Then finish."
fi

bad=""
nostatus=""
while IFS= read -r e; do
  [ -n "$e" ] || continue
  name="$(basename "$e")"
  if ! printf '%s\n' "$name" | grep -Eq '^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}-[0-9]{2}-[0-9]{2}_[a-z0-9][a-z0-9-]*\.md$'; then bad="$bad $name"; fi
  if ! grep -q 'git status' "$e"; then nostatus="$nostatus $name"; fi
done <<EOF
$entries
EOF

if [ -n "$bad" ]; then
  alp_block_stop "rule 4: tracelog entries are named YYYY-MM-DDTHH-MM-SS_<slug>.md with a lowercase hyphenated slug. Rename:$bad. Then finish."
fi
if [ -n "$nostatus" ]; then
  alp_block_stop "rule 4: the tracelog entry must carry the git status output for the change. Add a fenced block with \`git status --short\` and the git diff you judge important to:$nostatus. Then finish."
fi
exit 0
