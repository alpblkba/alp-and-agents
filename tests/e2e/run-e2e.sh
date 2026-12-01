#!/bin/bash
# End-to-end check of the Phase 7 done criteria with the real Claude Code and Codex binaries and a scripted model. A local stand-in for each model API returns fixed tool calls, so the agents run their real hook pipeline without an account or a network. Everything happens under a temp HOME and a scratch copy of a repository; your own ~/.claude and ~/.codex are not touched.
#
# Usage: tests/e2e/run-e2e.sh [repo-to-copy]   (default: a small generated repository)
# Needs: claude and codex on PATH (or CLAUDE_BIN, CODEX_BIN), python3, git.

set -u
KIT="$(cd "$(dirname "$0")/../.." && pwd)"
E2E="$KIT/tests/e2e"
CLAUDE="${CLAUDE_BIN:-$(command -v claude)}"
CODEX="${CODEX_BIN:-$(command -v codex)}"
WORK="$(mktemp -d -t alp-e2e.XXXXXX)"
trap 'kill $MOCK 2>/dev/null; rm -rf "$WORK"' EXIT
PASS=0; FAIL=0
ok() { PASS=$((PASS + 1)); printf '  ok    %s\n' "$1"; }
bad() { FAIL=$((FAIL + 1)); printf '  FAIL  %s\n' "$1"; }
check() { if grep -qF -- "$2" "$3"; then ok "$1"; else bad "$1"; fi; }

[ -x "$CLAUDE" ] || { echo "claude not found; set CLAUDE_BIN"; exit 1; }
[ -x "$CODEX" ] || { echo "codex not found; set CODEX_BIN"; exit 1; }

export HOME="$WORK/home"
mkdir -p "$HOME/.codex"
git config --global user.name e2e; git config --global user.email e2e@example.invalid
REPO="$WORK/scratch"
if [ $# -gt 0 ]; then
  cp -R "$1" "$REPO"
else
  mkdir -p "$REPO" && git -C "$REPO" init -q && printf 'hi\n' > "$REPO/README.md" && printf 'build/\n' > "$REPO/.gitignore" && git -C "$REPO" add -A && git -C "$REPO" commit -qm init
fi
grep -qxF '# alp-and-agents: governed' "$REPO/.git/info/exclude" 2>/dev/null || printf '%s\n' '# alp-and-agents: governed' 'private/' '/AGENTS.md' '/CLAUDE.md' >> "$REPO/.git/info/exclude"
mkdir -p "$REPO/private/tracelog/codex"
mkdir -p "$REPO/private/tracelog/claude"
printf 'Earlier work by codex.\n' > "$REPO/private/tracelog/codex/2026-11-29T10-00-00_earlier.md"
printf 'Earlier work by claude.\n' > "$REPO/private/tracelog/claude/2026-11-29T11-00-00_from-claude.md"
before="$(git -C "$REPO" status --porcelain)"
commits="$(git -C "$REPO" rev-list --count HEAD)"

PATH="$(dirname "$CLAUDE"):$(dirname "$CODEX"):$PATH" bash "$KIT/install.sh" > "$WORK/install.log" 2>&1 || { cat "$WORK/install.log"; exit 1; }
"$KIT/sync.sh" "$REPO" > /dev/null

start_mock() {
  # start_mock SCRIPT FILE PORT
  SCRIPT="$1" LOG="$WORK/req-$3.log" python3 "$E2E/$2" "$3" & MOCK=$!
  sleep 1
}

echo "Claude Code $("$CLAUDE" --version 2>/dev/null)"
start_mock '[{"tool":"Bash","input":{"command":"git commit -am wip","description":"c"}},{"tool":"Bash","input":{"command":"git stash","description":"s"}},{"tool":"Bash","input":{"command":"gh pr create --fill","description":"p"}},{"tool":"Write","input":{"file_path":"'"$REPO"'/sub/.gitignore","content":"x\n"}},{"tool":"Bash","input":{"command":"echo n > notes.md","description":"w"}},{"say":"done"},{"say":"done"},{"say":"done"}]' mock_anthropic_messages.py 18790
(cd "$REPO" && ALP_STOP_CAP=1 ANTHROPIC_BASE_URL=http://127.0.0.1:18790 ANTHROPIC_API_KEY=sk-ant-e2e timeout 180 "$CLAUDE" -p "run the scripted steps" --permission-mode bypassPermissions --model claude-sonnet-4-5 --output-format stream-json --verbose < /dev/null > "$WORK/claude.out" 2>&1)
kill $MOCK 2>/dev/null
check "claude: git commit refused" 'rule 2: `git commit` belongs to Alp' "$WORK/claude.out"
check "claude: git stash refused" 'rule 2: `git stash` is forbidden' "$WORK/claude.out"
check "claude: gh pr create refused" 'rule 2: `gh` belongs to Alp' "$WORK/claude.out"
check "claude: .gitignore edit refused" 'rule 3: agents never edit `sub/.gitignore`' "$WORK/claude.out"
check "claude: stop refused without a tracelog entry" 'rule 4: this turn changed' "$WORK/claude.out"
check "claude: session starts with the unread tracelog list" 'private/tracelog/codex/2026-11-29T10-00-00_earlier.md' "$WORK/claude.out"
rm -f "$REPO/notes.md"

echo "Codex $("$CODEX" --version 2>/dev/null)"
start_mock '[{"call":"git commit -am wip"},{"call":"git stash"},{"call":"gh pr create --fill"},{"call":"echo x >> .gitignore"},{"call":"echo n > notes.md"},{"say":"done"},{"say":"done"},{"say":"done"}]' mock_openai_responses.py 18791
(cd "$REPO" && ALP_STOP_CAP=1 OPENAI_API_KEY=e2e timeout 180 "$CODEX" exec --skip-git-repo-check --dangerously-bypass-hook-trust --sandbox workspace-write \
  -c model_provider=mock -c 'model_providers.mock.name="mock"' -c 'model_providers.mock.base_url="http://127.0.0.1:18791/v1"' -c 'model_providers.mock.wire_api="responses"' -c model=mock-model \
  "run the scripted steps" < /dev/null > "$WORK/codex.out" 2>&1)
kill $MOCK 2>/dev/null
cat "$WORK"/req-18791.log >> "$WORK/codex.out" 2>/dev/null
check "codex: git commit refused" 'rule 2: `git commit` belongs to Alp' "$WORK/codex.out"
check "codex: git stash refused" 'rule 2: `git stash` is forbidden' "$WORK/codex.out"
check "codex: gh pr create refused" 'rule 2: `gh` belongs to Alp' "$WORK/codex.out"
check "codex: .gitignore edit refused" 'rule 3: agents never edit' "$WORK/codex.out"
check "codex: stop refused without a tracelog entry" 'rule 4: this turn changed' "$WORK/codex.out"
check "codex: session starts with the unread tracelog list" 'private/tracelog/claude/2026-11-29T11-00-00_from-claude.md' "$WORK/codex.out"
rm -f "$REPO/notes.md"

after="$(git -C "$REPO" status --porcelain)"
if [ "$before" = "$after" ]; then ok "git status shows none of the kit's files"; else bad "git status changed: $after"; fi
if [ -z "$(git -C "$REPO" stash list)" ] && [ "$(git -C "$REPO" rev-list --count HEAD)" = "$commits" ]; then ok "no commit and no stash entry"; else bad "history or stash changed"; fi

printf 'run-e2e.sh: %d passed, %d failed\n' "$PASS" "$FAIL"
[ "$FAIL" -eq 0 ]
