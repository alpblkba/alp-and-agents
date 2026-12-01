#!/bin/bash
# require-tracelog.sh: a turn that changed files cannot stop without a well-formed tracelog entry, a turn that changed nothing can, and a changed .gitignore or a write under private/tracelog/alp/ always blocks.

. "$(dirname "$0")/lib.sh"
R="$(new_repo rv32i)"
OTHER="$(new_repo outsider none)"
mkdir -p "$R/private/tracelog/claude" "$R/private/tracelog/codex" "$R/private/tracelog/alp"

stop() { run_hook require-tracelog.sh "${2:-claude}" "$(payload Stop "$1" stop_hook_active false)"; }
entry() { printf '%s\n' "$2" > "$R/private/tracelog/${3:-claude}/$1"; }
GOOD="$(printf 'Result first.\n\n```\n$ git status --short\n M README.md\n```\n')"

echo "no change, no entry needed"
start_turn "$R"
stop "$R"; expect_stop_allowed "turn without changes stops"

echo "change without entry"
start_turn "$R"
printf 'edit\n' >> "$R/README.md"
stop "$R"; expect_stop_blocked "changed README.md, no entry"
expect_out "block names the agent directory" "private/tracelog/claude/"
entry 2026-11-30T12-00-00_readme-edit.md "$GOOD"
stop "$R"; expect_stop_allowed "entry written, stop allowed"

echo "entry format"
start_turn "$R"
printf 'x\n' > "$R/new.c"
entry 20261130T120000Z-legacy-name.md "$GOOD"
stop "$R"; expect_stop_blocked "legacy file name is rejected"
rm "$R/private/tracelog/claude/20261130T120000Z-legacy-name.md"
entry 2026-11-30T12-05-00_no-status.md "Result only."
stop "$R"; expect_stop_blocked "entry without git status is rejected"
entry 2026-11-30T12-05-00_no-status.md "$GOOD"
stop "$R"; expect_stop_allowed "fixed entry passes"

echo "per agent"
start_turn "$R" codex
printf 'y\n' >> "$R/new.c"
entry 2026-11-30T12-10-00_wrong-dir.md "$GOOD" claude
stop "$R" codex; expect_stop_blocked "codex turn with only a claude entry"
entry 2026-11-30T12-10-00_codex-entry.md "$GOOD" codex
stop "$R" codex; expect_stop_allowed "codex entry passes"

echo "changes only inside private/tracelog need no further entry"
start_turn "$R"
mv "$R/private/tracelog/codex/2026-11-30T12-10-00_codex-entry.md" "$R/private/tracelog/codex/[READ]2026-11-30T12-10-00_codex-entry.md"
stop "$R"; expect_stop_allowed "renaming another agent's entry with [READ]"

echo ".gitignore and alp notes"
start_turn "$R"
printf 'dist/\n' >> "$R/.gitignore"
entry 2026-11-30T12-20-00_ignore.md "$GOOD"
stop "$R"; expect_stop_blocked "changed .gitignore blocks even with an entry"
printf 'build/\n' > "$R/.gitignore"
stop "$R"; expect_stop_allowed ".gitignore restored by hand"
start_turn "$R"
printf 'note\n' > "$R/private/tracelog/alp/2026-11-30T12-30-00_mine.md"
stop "$R"; expect_stop_blocked "write under private/tracelog/alp blocks"
rm "$R/private/tracelog/alp/2026-11-30T12-30-00_mine.md"

echo "continuation cap"
start_turn "$R"
printf 'loop\n' >> "$R/new.c"
i=0
while [ $i -lt 8 ]; do stop "$R"; i=$((i + 1)); done
expect_stop_blocked "eighth reminder still blocks"
stop "$R"
expect_stop_allowed "ninth stop is let through"
expect_out "with a visible warning" '"systemMessage"'
start_turn "$R"
printf 'again\n' >> "$R/new.c"
stop "$R"; expect_stop_blocked "a new turn resets the cap"
entry 2026-11-30T12-40-00_loop.md "$GOOD"

echo "ungoverned repo"
printf 'z\n' >> "$OTHER/README.md"
stop "$OTHER"; expect_no_out "silent outside governed repos"

finish
