#!/bin/bash
# PostToolUse and Stop hook for the mechanical part of rule 6. It lints the Markdown files this turn changed, plus this agent's tracelog entries from this turn, against style/STYLE.md. In warn mode it reports findings to the agent after the tool call; in block mode (ALP_PROSE_LINT_MODE=block) it also keeps the agent from stopping until the findings are fixed. Usage: lint-prose.sh <agent>.

. "$(dirname "$0")/lib.sh"
ALP_AGENT="${1:-${ALP_AGENT:-claude}}"
alp_read_payload
alp_have_parser || exit 0
root="$(alp_repo_root "$(alp_cwd)")" || exit 0
alp_governed "$root" || exit 0
ALP_ROOT="$root"

event="$(alp_field hook_event_name)"
[ -n "$event" ] || event="PostToolUse"
[ "$event" = "Stop" ] && [ "$ALP_PROSE_LINT_MODE" != "block" ] && exit 0

marker="$(alp_turn_marker "$root")"
st="$(alp_state_dir "$root")" || exit 0

files="$( { alp_turn_changed "$root"
  find "$root/private/tracelog/$ALP_AGENT" -type f -name '*.md' -newer "$marker" 2>/dev/null | sed "s|^$root/||"
  f="$(alp_field tool_input.file_path)"; [ -n "$f" ] && alp_relpath "$root" "$f"
} | grep -E '\.(md|markdown)$' | LC_ALL=C sort -u)"
[ -n "$files" ] || exit 0

findings=""
while IFS= read -r f; do
  [ -f "$root/$f" ] || continue
  # In warn mode each version of a file is reported once, so the same warning does not repeat after every tool call.
  if [ "$event" != "Stop" ]; then
    h="$(git -C "$root" hash-object -- "$root/$f" 2>/dev/null)"
    seen="$st/lint-$(alp_session_key).seen"
    if [ -f "$seen" ] && grep -qxF "$h" "$seen"; then continue; fi
    printf '%s\n' "$h" >> "$seen"
  fi
  out="$(cd "$root" && LC_ALL=C "$ALP_AWK" -v BANNED="$ALP_KIT_DIR/style/banned-phrases.txt" -f "$ALP_HOOKS_DIR/lint-prose.awk" "$f" | head -20)"
  [ -n "$out" ] && findings="$findings$out
"
done <<EOF
$files
EOF
[ -n "$findings" ] || exit 0

msg="style/STYLE.md mechanical check found:
$findings
Fix each line in place without changing its meaning, then run the pre-return scan from STYLE.md."

if [ "$event" = "Stop" ]; then
  alp_block_stop "rule 6: $msg"
elif [ "$ALP_PROSE_LINT_MODE" = "block" ]; then
  printf '{"decision":"block","reason":%s}\n' "$(alp_json_str "alp-and-agents, rule 6: $msg")"
else
  alp_context PostToolUse "alp-and-agents, rule 6 (warning): $msg"
fi
exit 0
