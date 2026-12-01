#!/bin/bash
# lint-prose.sh: mechanical STYLE.md findings reach the agent as a warning, repeat only when the file changes, and block the stop in block mode.

. "$(dirname "$0")/lib.sh"
R="$(new_repo fpgatest)"

post() { run_hook lint-prose.sh claude "$(payload PostToolUse "$R" tool_name Write tool_input.file_path "$R/$1")"; }

start_turn "$R"
printf '# Notes on the build\n\nThe build runs in one pass.\n\n```\nmake && echo "done" -> ok\n```\n' > "$R/clean.md"
post clean.md
expect_no_out "clean file, no finding"

printf '# Build Results For The Board\n\nThe run passed \342\200\224 twice.\n\nInputs -> outputs.\n\nLet us delve into it. Moreover, it works.\n\n## Why does it fail?\n\nUse `a -> b` in code only.\n\n<!-- alp-lint: off -->\nmoreover and delve are quoted here\n<!-- alp-lint: on -->\n' > "$R/bad.md"
post bad.md
expect_out "warning goes to the agent as context" '"additionalContext"'
expect_out "em dash" "bad.md:3: em dash"
expect_out "arrow" "bad.md:5: arrow in prose"
expect_out "banned phrase delve" 'banned phrase \"delve\"'
expect_out "banned phrase moreover" 'banned phrase \"moreover\"'
expect_out "title case heading" "bad.md:1: title-case heading"
expect_out "question heading" "bad.md:9: heading phrased as a question"
if printf '%s' "$OUT" | grep -q 'bad.md:11:'; then bad "inline code skipped"; else ok "inline code skipped"; fi
if printf '%s' "$OUT" | grep -q 'bad.md:14:'; then bad "alp-lint off region skipped"; else ok "alp-lint off region skipped"; fi

post bad.md
expect_no_out "same version is reported once"

run_hook lint-prose.sh claude "$(payload Stop "$R" stop_hook_active false)"
expect_stop_allowed "warn mode never blocks the stop"

export ALP_PROSE_LINT_MODE=block
run_hook lint-prose.sh claude "$(payload Stop "$R" stop_hook_active false)"
expect_stop_blocked "block mode blocks the stop"
printf 'fixed\n' >> "$R/bad.md"
post bad.md
expect_out "block mode PostToolUse uses decision block" '"decision":"block"'
unset ALP_PROSE_LINT_MODE

finish
