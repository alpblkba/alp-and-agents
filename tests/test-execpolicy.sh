#!/bin/bash
# codex/rules/alp-and-agents.rules: `codex execpolicy check` forbids every rule 2 command a prefix can express and leaves rule 1 commands alone. Skipped with a note when the codex binary is missing; set CODEX_BIN to point at one.

. "$(dirname "$0")/lib.sh"
CODEX="${CODEX_BIN:-$(command -v codex)}"
RULES="$KIT/codex/rules/alp-and-agents.rules"
if [ -z "$CODEX" ] || [ ! -x "$CODEX" ]; then
  echo "  skip  codex not found; install it or set CODEX_BIN"
  finish
  exit $?
fi

decision() {
  # shellcheck disable=SC2086
  "$CODEX" execpolicy check --rules "$RULES" $1 2>&1 | sed -n 's/.*"decision":"\([a-z]*\)"}$/\1/p'
}

check() {
  d="$(decision "$2")"
  [ -n "$d" ] || d="none"
  if [ "$1" = forbidden ] && [ "$d" = forbidden ]; then ok "forbidden  $2"
  elif [ "$1" = none ] && [ "$d" = none ]; then ok "not matched $2"
  else bad "$2" "expected $1, got $d"
  fi
}

for c in "git commit -m x" "git commit --amend" "git push" "git push --force" "git pull" "git fetch" \
  "git stash" "git stash list" "git stash pop" "git tag v1" "git config user.name x" \
  "git rebase main" "git reset --hard" "git revert HEAD" "git merge topic" "git cherry-pick abc" "git am x.patch" \
  "git checkout main" "git switch topic" "git branch -D topic" "git worktree add ../x" \
  "git restore --staged f" "git clean -fdx" "git remote -v" "git ls-remote origin" "git clone x" \
  "git mv a b" "git rm f" "git gc" "git reflog expire" "git update-ref HEAD x" \
  "git add ." "git add -A" "git add -u" "git add -p" "git add --all" "git add -f x" \
  "gh pr create" "gh issue list" "gh api user" "hub pull-request"; do
  check forbidden "$c"
done
for c in "git status" "git diff" "git log --oneline" "git show HEAD" "git blame f" "git ls-files" \
  "git rev-parse HEAD" "git add -N f.txt" "git add --intent-to-add f.txt" "ls -la" "make test"; do
  check none "$c"
done
finish
