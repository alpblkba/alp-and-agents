#!/bin/bash
# guard-git.sh: every rule 2 operation is blocked in plain and hidden forms, rule 1 operations run, and `git add -N` accepts only files changed in this turn.

. "$(dirname "$0")/lib.sh"
R="$(new_repo laxity)"
mkdir -p "$R/sub"
OTHER="$(new_repo outsider https://github.com/someone-else/outsider.git)"
MARKED="$(new_repo localonly marker)"
git -C "$R" config alias.ci commit
git -C "$R" config alias.lg "log --oneline"
git -C "$R" config alias.sneaky '!git push origin main'

check() {
  # check EXPECT CWD COMMAND
  run_hook guard-git.sh claude "$(payload PreToolUse "$2" tool_name Bash tool_input.command "$3")"
  if [ "$1" = deny ]; then expect_denied "deny  $3"; else expect_allowed "allow $3"; fi
}

echo "blocked in a governed repo"
for c in \
  'git commit -m "wip"' \
  'git commit --amend --no-edit' \
  'git push' 'git push --force origin main' 'git pull' 'git fetch --all' \
  'git stash' 'git stash list' 'git stash pop' 'git stash push -m x' \
  'git tag v1.0' 'git rebase main' 'git reset --hard HEAD~1' 'git revert HEAD' \
  'git merge feature' 'git cherry-pick abc123' 'git checkout -b topic' 'git checkout main' \
  'git checkout -- README.md' 'git switch -c topic' 'git branch topic' 'git branch -D topic' \
  'git clean -fdx' 'git restore --staged README.md' 'git restore README.md' \
  'git remote add up https://example.invalid/x.git' 'git config user.name x' \
  'git add .' 'git add -A' 'git add README.md' 'git add -p' 'git add -N .' 'git add -N sub/' \
  'git grep foo' 'git worktree add ../wt' 'git gc' \
  'gh pr create --fill' 'gh issue create' 'gh api repos/alpblkba/laxity' 'hub pull-request' \
  'FOO=1 git commit -m x' 'env git push' 'env -i PATH=/usr/bin git push' \
  'command git stash' 'exec git stash' 'nohup git push &' 'time git commit -m x' \
  'nice -n 5 git push' 'timeout 10 git fetch' 'sudo -u alp git push' 'xcrun git commit -m x' \
  '/usr/bin/git commit -m x' '/opt/homebrew/bin/git push' \
  'sh -c "git commit -m x"' "bash -lc 'git stash'" "zsh -c 'cd sub && git push'" \
  'bash -o pipefail -c "git rebase main"' \
  'eval "git commit -m x"' 'echo $(git tag v2)' 'echo `git stash`' 'cat <(git push)' \
  'git status; git commit -m x' 'git status && git push' 'false || git stash' 'git log | git commit -F -' \
  'git status & git push' \
  "$(printf 'git status\ngit push')" \
  'ls | xargs git rm' 'ls | xargs -I{} git add {}' 'find . -name "*.md" -exec git add {} \;' \
  'printf "git push\n" | sh' 'echo git commit -m x | bash' \
  "$(printf 'bash <<EOF\ngit push\nEOF')" \
  'git -C . commit -m x' 'git -C sub push' 'git --git-dir=.git --work-tree=. commit -m x' \
  'git --no-pager -c color.ui=never stash' 'git -c alias.st=stash st' \
  'git ci -m x' 'git sneaky' \
  'gc -m x' 'gp' 'gsta' 'gcm' 'grhh' 'gco main' \
  'python3 -c "import subprocess; subprocess.run([\"git\", \"push\"])"' \
  'node -e "require(\"child_process\").execSync(\"gh pr create\")"' \
  'watch -n 5 git fetch' \
  ; do check deny "$R" "$c"; done

echo "allowed in a governed repo"
for c in \
  'git check-ignore -v private/x' 'git check-ignore --no-index sub/a' \
  'git status' 'git status --short' 'git diff' 'git diff --stat HEAD~1' 'git log --oneline -5' \
  'git show HEAD:README.md' 'git blame README.md' 'git ls-files' 'git rev-parse HEAD' \
  'git --no-pager log -1' 'git -C sub status' '/usr/bin/git diff' 'git lg' 'git --version' 'git help commit' \
  'git status | head -5' 'cd sub && git log' 'echo "git push is forbidden here"' 'grep -rn "git commit" docs' \
  "printf '%s\n' 'git stash'" 'ls -la' 'make test' 'command -v git' \
  ; do check allow "$R" "$c"; done

echo "outside a governed repo the guard is silent"
check allow "$OTHER" 'git commit -m x'
check allow "$OTHER" 'git push --force'
check allow "$OTHER" 'gh pr create'
check deny "$OTHER" "git -C $R commit -m x"
check deny "$OTHER" "cd $R && git stash"
check deny "$MARKED" 'git commit -m x'

echo "git add -N only on files changed in this turn"
start_turn "$R"
printf 'new\n' > "$R/new.txt"
printf 'more\n' >> "$R/README.md"
printf 'x\n' > "$R/sub/inner.txt"
check allow "$R" 'git add -N new.txt'
check allow "$R" 'git add --intent-to-add new.txt'
check allow "$R" 'git add -N README.md'
check allow "$R" 'git add -N new.txt sub/inner.txt'
check allow "$R/sub" 'git add -N inner.txt'
check allow "$R" 'git add -N -- new.txt'
check deny "$R" 'git add -N .gitignore'
check deny "$R" 'git add -N missing.txt'
check deny "$R" 'git add -N new.txt .gitignore'
check deny "$R" 'git add -N "*.txt"'
check deny "$R" 'git add -N -f new.txt'
start_turn "$R"
check deny "$R" 'git add -N new.txt'

finish
