#!/bin/bash
# Shared helpers for the alp-and-agents hooks. Sourced by every hook, never run directly. Written for /bin/bash 3.2 and BSD userland, so it avoids associative arrays, mapfile, ${var,,}, GNU-only flags and readlink -f.

# Prose lint mode: "warn" reports findings to the agent, "block" stops the turn until they are fixed.
ALP_PROSE_LINT_MODE="${ALP_PROSE_LINT_MODE:-warn}"

# Read-only git subcommands allowed on top of rule 1, separated by spaces, for example "grep ls-tree cat-file". Empty until Alp decides otherwise.
ALP_GIT_READONLY_EXTRA="${ALP_GIT_READONLY_EXTRA:-}"

# The awk the hooks run. macOS ships BWK awk, and the tests run the hooks under it too through ALP_AWK=original-awk.
ALP_AWK="${ALP_AWK:-awk}"

ALP_OWNER="alpblkba"
ALP_MARKER="# alp-and-agents: governed"
ALP_HOOKS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ALP_KIT_DIR="$(cd "$ALP_HOOKS_DIR/.." && pwd)"
ALP_PAYLOAD=""
ALP_TAB="$(printf '\t')"

# The agent name decides the tracelog directory. Hook wiring passes it as the first argument.
alp_agent() {
  if [ -n "${ALP_AGENT:-}" ]; then printf '%s\n' "$ALP_AGENT"; else printf 'claude\n'; fi
}

alp_read_payload() {
  ALP_PAYLOAD="$(cat)"
  # ALP_HOOK_DEBUG=<file> appends every payload with the hook name, for checking what a platform actually sends.
  if [ -n "${ALP_HOOK_DEBUG:-}" ]; then
    printf '%s %s\n' "$(basename "$0")" "$ALP_PAYLOAD" >> "$ALP_HOOK_DEBUG"
  fi
}

alp_have() {
  # ALP_NO_JQ=1 hides jq, so that the tests also exercise the python3 fallback.
  if [ "$1" = jq ] && [ -n "${ALP_NO_JQ:-}" ]; then return 1; fi
  command -v "$1" >/dev/null 2>&1
}

# alp_field a.b.c prints the value at that path of the payload: a string as is, an array of scalars joined by spaces, anything else as JSON, and nothing when the path is absent.
alp_field() {
  if alp_have jq; then
    printf '%s' "$ALP_PAYLOAD" | jq -r --arg p "$1" '
      getpath($p | split(".")) as $v
      | if $v == null then empty
        elif ($v | type) == "string" then $v
        elif ($v | type) == "array" then ($v | map(if type == "string" then . else tojson end) | join(" "))
        else ($v | tojson) end' 2>/dev/null
  elif alp_have python3; then
    printf '%s' "$ALP_PAYLOAD" | python3 -c '
import json, sys
try:
    v = json.load(sys.stdin)
except Exception:
    sys.exit(0)
for k in sys.argv[1].split("."):
    if isinstance(v, dict) and k in v:
        v = v[k]
    else:
        sys.exit(0)
if v is None:
    sys.exit(0)
if isinstance(v, str):
    sys.stdout.write(v)
elif isinstance(v, list):
    sys.stdout.write(" ".join(x if isinstance(x, str) else json.dumps(x) for x in v))
else:
    sys.stdout.write(json.dumps(v))
' "$1"
  else
    return 3
  fi
}

# alp_strings a.b prints every string found anywhere under that path, one after another, separated by newlines.
alp_strings() {
  if alp_have jq; then
    printf '%s' "$ALP_PAYLOAD" | jq -r --arg p "$1" 'getpath($p | split(".")) | .. | strings' 2>/dev/null
  elif alp_have python3; then
    printf '%s' "$ALP_PAYLOAD" | python3 -c '
import json, sys
try:
    v = json.load(sys.stdin)
except Exception:
    sys.exit(0)
for k in sys.argv[1].split("."):
    v = v.get(k) if isinstance(v, dict) else None
def walk(x):
    if isinstance(x, str):
        print(x)
    elif isinstance(x, dict):
        for y in x.values(): walk(y)
    elif isinstance(x, list):
        for y in x: walk(y)
walk(v)
' "$1"
  else
    return 3
  fi
}

alp_have_parser() { alp_have jq || alp_have python3; }

# JSON string escaping without jq, for hook output.
alp_json_str() {
  if alp_have jq; then
    printf '%s' "$1" | jq -Rs .
  elif alp_have python3; then
    printf '%s' "$1" | python3 -c 'import json,sys; sys.stdout.write(json.dumps(sys.stdin.read()))'
  else
    printf '"%s"' "$(printf '%s' "$1" | sed -e 's/\\/\\\\/g' -e 's/"/\\"/g' | tr '\n\t' '  ')"
  fi
}

# The working directory the agent is in, taken from the payload and falling back to the hook's own.
alp_cwd() {
  local c
  c="$(alp_field cwd)"
  if [ -n "$c" ] && [ -d "$c" ]; then printf '%s\n' "$c"; else pwd; fi
}

# alp_repo_root DIR prints the top level of the git work tree that contains DIR, or fails.
alp_repo_root() {
  [ -d "$1" ] || return 1
  git -C "$1" rev-parse --show-toplevel 2>/dev/null
}

# alp_governed ROOT succeeds when the origin remote is under github.com/alpblkba/ or the clone's info/exclude carries the marker.
alp_governed() {
  local root="$1" url excl
  [ -n "$root" ] || return 1
  url="$(git -C "$root" config --get remote.origin.url 2>/dev/null)"
  case "$url" in
    *github.com:${ALP_OWNER}/*|*github.com/${ALP_OWNER}/*) return 0 ;;
  esac
  excl="$(git -C "$root" rev-parse --git-path info/exclude 2>/dev/null)"
  case "$excl" in /*) ;; *) excl="$root/$excl" ;; esac
  [ -f "$excl" ] && grep -qxF "$ALP_MARKER" "$excl"
}

# alp_state_dir ROOT prints a per-clone directory inside .git where hooks keep turn snapshots. It is never part of the work tree, so it never shows in git status.
alp_state_dir() {
  local d
  d="$(git -C "$1" rev-parse --absolute-git-dir 2>/dev/null)" || return 1
  mkdir -p "$d/alp-and-agents" 2>/dev/null || return 1
  printf '%s\n' "$d/alp-and-agents"
}

alp_session_key() {
  local s
  s="$(alp_field session_id | tr -cd 'A-Za-z0-9_-')"
  [ -n "$s" ] || s="default"
  printf '%s\n' "$s"
}

# alp_snapshot ROOT prints "hash<TAB>path" for every dirty or untracked path, sorted. Ignored and excluded paths, including private/, never appear.
alp_snapshot() {
  local root="$1" tmp
  tmp="$(mktemp -t alp-snap.XXXXXX)" || return 1
  git -C "$root" status --porcelain=v1 -z -uall --no-renames 2>/dev/null | tr '\0' '\n' | cut -c4- | sort -u > "$tmp"
  while IFS= read -r p; do
    [ -n "$p" ] || continue
    if [ -f "$root/$p" ] && [ ! -L "$root/$p" ]; then
      printf '%s\t%s\n' "$(git -C "$root" hash-object -- "$p" 2>/dev/null)" "$p"
    else
      printf '%s\t%s\n' "-" "$p"
    fi
  done < "$tmp" | LC_ALL=C sort
  rm -f "$tmp"
}

# alp_turn_begin ROOT records the start of a turn: a marker file for its time and a snapshot of the dirty paths.
alp_turn_begin() {
  local root="$1" st key
  st="$(alp_state_dir "$root")" || return 0
  key="$(alp_session_key)"
  alp_snapshot "$root" > "$st/turn-$key.snap"
  touch "$st/turn-$key.start"
  rm -f "$st/stop-blocks-$key"
}

# alp_turn_marker ROOT prints the turn start marker, creating marker and snapshot if no turn was recorded.
alp_turn_marker() {
  local root="$1" st key
  st="$(alp_state_dir "$root")" || return 1
  key="$(alp_session_key)"
  if [ ! -f "$st/turn-$key.start" ] || [ ! -f "$st/turn-$key.snap" ]; then
    alp_snapshot "$root" > "$st/turn-$key.snap"
    touch "$st/turn-$key.start"
    printf '%s\n' "$st/turn-$key.start"
    return 2
  fi
  printf '%s\n' "$st/turn-$key.start"
}

# alp_turn_changed ROOT prints the repo-relative paths whose content changed since the turn started, one per line.
alp_turn_changed() {
  local root="$1" st key now
  st="$(alp_state_dir "$root")" || return 0
  key="$(alp_session_key)"
  [ -f "$st/turn-$key.snap" ] || return 0
  now="$(mktemp -t alp-now.XXXXXX)" || return 0
  alp_snapshot "$root" > "$now"
  LC_ALL=C comm -3 "$st/turn-$key.snap" "$now" | sed "s/^$ALP_TAB//" | cut -f2- | LC_ALL=C sort -u
  rm -f "$now"
}

# alp_relpath ROOT PATH prints PATH relative to ROOT when it lies inside ROOT, and fails otherwise. PATH may be relative to the payload cwd.
alp_relpath() {
  local root="$1" p="$2" cwd dir base
  case "$p" in
    /*) ;;
    *) cwd="$(alp_cwd)"; p="$cwd/$p" ;;
  esac
  dir="$(dirname "$p")"; base="$(basename "$p")"
  if [ -d "$dir" ]; then dir="$(cd "$dir" 2>/dev/null && pwd -P)"; fi
  root="$(cd "$root" && pwd -P)"
  p="$dir/$base"
  case "$p" in
    "$root"/*) printf '%s\n' "${p#$root/}" ;;
    *) return 1 ;;
  esac
}

# alp_block_tool RULE MESSAGE denies a PreToolUse call on both Claude Code and Codex: JSON on stdout, the message on stderr, exit 2.
alp_block_tool() {
  local msg="alp-and-agents, rule $1: $2"
  printf '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny","permissionDecisionReason":%s}}\n' "$(alp_json_str "$msg")"
  printf '%s\n' "$msg" >&2
  exit 2
}

# Stop blocks allowed per turn before the hook lets the agent stop with a visible warning. Claude Code caps continuations at 8 by itself; Codex 0.172 has no cap, so an agent that cannot satisfy a Stop hook would loop until it is interrupted.
ALP_STOP_CAP="${ALP_STOP_CAP:-8}"
ALP_ROOT=""

# alp_block_stop MESSAGE keeps the agent working at Stop, through the decision field both platforms read. Set ALP_ROOT first so that the per-turn cap applies.
alp_block_stop() {
  local st key f n
  if [ -n "$ALP_ROOT" ] && st="$(alp_state_dir "$ALP_ROOT")"; then
    key="$(alp_session_key)"
    f="$st/stop-blocks-$key"
    n="$(cat "$f" 2>/dev/null)"
    n=$(( ${n:-0} + 1 ))
    printf '%s\n' "$n" > "$f"
    if [ "$n" -gt "$ALP_STOP_CAP" ]; then
      printf '{"systemMessage":%s}\n' "$(alp_json_str "alp-and-agents: the agent stopped after $ALP_STOP_CAP reminders without fixing this: $1")"
      exit 0
    fi
  fi
  printf '{"decision":"block","reason":%s}\n' "$(alp_json_str "alp-and-agents: $1")"
  exit 0
}

# alp_context EVENT TEXT adds context the agent reads on its next request.
alp_context() {
  printf '{"hookSpecificOutput":{"hookEventName":"%s","additionalContext":%s}}\n' "$1" "$(alp_json_str "$2")"
}
