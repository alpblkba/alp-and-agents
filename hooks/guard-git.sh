#!/bin/bash
# PreToolUse guard for rules 1 and 2: blocks every git and gh operation outside the read-only set in a governed repository, and checks that `git add -N` names only files changed in this turn. Usage: guard-git.sh <agent>, with the hook payload on stdin.

. "$(dirname "$0")/lib.sh"
ALP_AGENT="${1:-${ALP_AGENT:-claude}}"
alp_read_payload

if ! alp_have_parser; then
  root="$(alp_repo_root "$PWD")"
  if alp_governed "$root"; then
    alp_block_tool 1 "this hook needs jq or python3 to read the command, and neither is installed. Install jq (brew install jq) and retry."
  fi
  exit 0
fi

cwd="$(alp_cwd)"
cmd="$(alp_field tool_input.command)"
[ -n "$cmd" ] || cmd="$(alp_field tool_input.cmd)"
[ -n "$cmd" ] || exit 0

tmp="$(mktemp -t alp-cmd.XXXXXX)" || exit 0
printf '%s' "$cmd" > "$tmp"
out="$(cd "$cwd" 2>/dev/null || cd /; LC_ALL=C "$ALP_AWK" -v CMDFILE="$tmp" -v CWD="$cwd" -v HOME="$HOME" -v EXTRA="$ALP_GIT_READONLY_EXTRA" -f "$ALP_HOOKS_DIR/git-parse.awk")"
rm -f "$tmp"
[ -n "$out" ] || exit 0

changed_for() {
  # Prints the repo-relative paths changed in this turn, or every dirty path when no turn start was recorded.
  local root="$1" rc
  alp_turn_marker "$root" >/dev/null
  rc=$?
  if [ "$rc" -eq 2 ]; then
    git -C "$root" status --porcelain=v1 -z -uall --no-renames 2>/dev/null | tr '\0' '\n' | cut -c4-
  else
    alp_turn_changed "$root"
  fi
}

while IFS="$ALP_TAB" read -r kind dir a b; do
  [ -n "$kind" ] || continue
  case "$dir" in
    /*) ;;
    .) dir="$cwd" ;;
    *) dir="$cwd/$dir" ;;
  esac
  root="$(alp_repo_root "$dir")" || root="$(alp_repo_root "$cwd")" || continue
  alp_governed "$root" || continue
  case "$kind" in
    BLOCK)
      alp_block_tool "$a" "$b"
      ;;
    ADDN)
      p="$a"
      case "$p" in /*) ;; *) p="$dir/$p" ;; esac
      rel="$(alp_relpath "$root" "$p")" || alp_block_tool 1 "\`git add -N $a\` names a path outside this repository."
      if [ ! -f "$root/$rel" ]; then
        alp_block_tool 1 "\`git add -N $a\` does not name a regular file. Name each file you changed in this turn."
      fi
      if ! changed_for "$root" | grep -qxF -- "$rel"; then
        alp_block_tool 1 "\`git add -N $a\` names a file that this turn did not create or change. Only files you changed in this turn may be marked with \`git add -N\`."
      fi
      ;;
  esac
done <<EOF
$out
EOF
exit 0
