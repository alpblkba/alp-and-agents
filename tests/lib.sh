#!/bin/bash
# Test helpers. Each test file sources this, builds throwaway repositories under a temp directory and feeds hook payloads on stdin. Runs on /bin/bash 3.2.

KIT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
HOOKS="$KIT/hooks"
PASS=0
FAIL=0
TMPROOT="$(mktemp -d -t alp-tests.XXXXXX)"
trap 'rm -rf "$TMPROOT"' EXIT
export GIT_CONFIG_NOSYSTEM=1
export HOME="$TMPROOT/home"
mkdir -p "$HOME"
git config --global user.name test
git config --global user.email test@example.invalid
git config --global init.defaultBranch main

# new_repo NAME [origin-url|marker|none] creates a repository with one commit and prints its path.
new_repo() {
  local d="$TMPROOT/$1"
  mkdir -p "$d"
  git -C "$d" init -q
  printf 'hello\n' > "$d/README.md"
  printf 'build/\n' > "$d/.gitignore"
  git -C "$d" add README.md .gitignore
  git -C "$d" commit -q -m init
  case "${2:-https://github.com/alpblkba/$1.git}" in
    none) ;;
    marker) printf '%s\n%s\n' '# alp-and-agents: governed' 'private/' >> "$d/.git/info/exclude" ;;
    *) git -C "$d" remote add origin "${2:-https://github.com/alpblkba/$1.git}"
       printf 'private/\n' >> "$d/.git/info/exclude" ;;
  esac
  printf '%s\n' "$d"
}

# payload EVENT CWD [KEY VALUE]... prints a hook payload. Keys under tool_input are written as tool_input.<key>.
payload() {
  local ev="$1" cwd="$2"
  shift 2
  python3 - "$ev" "$cwd" "$@" <<'PY'
import json, sys
ev, cwd = sys.argv[1], sys.argv[2]
d = {"session_id": "test-session", "hook_event_name": ev, "cwd": cwd, "transcript_path": "/dev/null"}
args = sys.argv[3:]
for i in range(0, len(args), 2):
    k, v = args[i], args[i + 1]
    if k.startswith("tool_input."):
        d.setdefault("tool_input", {})[k[len("tool_input."):]] = v
    else:
        d[k] = v
print(json.dumps(d))
PY
}

# run_hook SCRIPT AGENT PAYLOAD sets OUT, ERR and RC.
run_hook() {
  local errf="$TMPROOT/stderr"
  OUT="$(printf '%s' "$3" | /bin/bash "$HOOKS/$1" "$2" 2>"$errf")"
  RC=$?
  ERR="$(cat "$errf")"
}

ok() { PASS=$((PASS + 1)); printf '  ok    %s\n' "$1"; }
bad() { FAIL=$((FAIL + 1)); printf '  FAIL  %s\n' "$1"; [ -n "$2" ] && printf '        %s\n' "$2"; }

denied() { [ "$RC" -eq 2 ] && printf '%s' "$OUT" | grep -q '"permissionDecision":"deny"'; }
stop_blocked() { printf '%s' "$OUT" | grep -q '"decision":"block"'; }

expect_denied() { if denied; then ok "$1"; else bad "$1" "rc=$RC out=$OUT err=$ERR"; fi; }
expect_allowed() { if [ "$RC" -eq 0 ] && ! printf '%s' "$OUT" | grep -q 'deny'; then ok "$1"; else bad "$1" "rc=$RC out=$OUT err=$ERR"; fi; }
expect_stop_blocked() { if stop_blocked; then ok "$1"; else bad "$1" "rc=$RC out=$OUT err=$ERR"; fi; }
expect_stop_allowed() { if [ "$RC" -eq 0 ] && ! stop_blocked; then ok "$1"; else bad "$1" "rc=$RC out=$OUT err=$ERR"; fi; }
expect_out() { if printf '%s' "$OUT" | grep -qF -- "$2"; then ok "$1"; else bad "$1" "missing [$2] in: $OUT"; fi; }
expect_no_out() { if [ -z "$OUT" ]; then ok "$1"; else bad "$1" "unexpected output: $OUT"; fi; }

# start_turn REPO [AGENT] runs the UserPromptSubmit hook so that the repo has a turn snapshot, then waits a second so files written next are strictly newer than the marker.
start_turn() {
  run_hook turn-start.sh "${2:-claude}" "$(payload UserPromptSubmit "$1" prompt hi)"
  sleep 1
}

finish() {
  printf '%s: %d passed, %d failed\n' "$(basename "$0")" "$PASS" "$FAIL"
  [ "$FAIL" -eq 0 ]
}
