#!/bin/bash
# session-start.sh: a governed repo gets the standard summary and the unread entries of other agents, newest first; [READ] entries, this agent's own entries and Alp's notes are listed separately or not at all.

. "$(dirname "$0")/lib.sh"
R="$(new_repo dram)"
OTHER="$(new_repo outsider none)"
T="$R/private/tracelog"
mkdir -p "$T/claude" "$T/codex" "$T/alp" "$T/vibe"
touch "$T/codex/2026-11-28T09-00-00_older.md" "$T/codex/2026-11-29T09-00-00_newer.md" "$T/codex/[READ]2026-11-27T09-00-00_seen.md"
touch "$T/vibe/2026-11-30T08-00-00_vibe-run.md" "$T/claude/2026-11-26T09-00-00_mine.md" "$T/alp/2026-11-25T09-00-00_learning.md"

run_hook session-start.sh claude "$(payload SessionStart "$R" source startup)"
expect_out "context is SessionStart additionalContext" '"hookEventName":"SessionStart"'
expect_out "summary names the standard" "alp-and-agents standard"
expect_out "unread count" "3 unread tracelog entries"
expect_out "vibe entry listed" "private/tracelog/vibe/2026-11-30T08-00-00_vibe-run.md"
if printf '%s' "$OUT" | grep -q '\[READ\]2026-11-27'; then bad "READ entry hidden"; else ok "READ entry hidden"; fi
first="$(printf '%s' "$OUT" | grep -o 'private/tracelog/[a-z]*/2026-11-[0-9]*T' | head -1)"
if [ "$first" = "private/tracelog/vibe/2026-11-30T" ]; then ok "newest first"; else bad "newest first" "$first"; fi
expect_out "own entries listed for continuity" "private/tracelog/claude/2026-11-26T09-00-00_mine.md"
expect_out "Alp's notes listed" "private/tracelog/alp/2026-11-25T09-00-00_learning.md"

run_hook session-start.sh codex "$(payload SessionStart "$R" source startup)"
expect_out "codex sees claude's entry as unread" "private/tracelog/claude/2026-11-26T09-00-00_mine.md"

run_hook session-start.sh claude "$(payload SessionStart "$OTHER" source startup)"
expect_no_out "silent outside governed repos"

i=0
while [ $i -lt 40 ]; do touch "$T/codex/2026-10-01T00-00-$(printf '%02d' $i)_bulk.md"; i=$((i + 1)); done
run_hook session-start.sh claude "$(payload SessionStart "$R" source startup)"
expect_out "list is capped" "older ones in private/tracelog/"
size="$(printf '%s' "$OUT" | wc -c | tr -d ' ')"
if [ "$size" -lt 4000 ]; then ok "context stays under 4000 bytes ($size)"; else bad "context size" "$size"; fi

finish
