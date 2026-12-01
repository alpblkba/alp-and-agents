#!/bin/bash
# PostToolUse and Stop hook for the port-width rule in standard/coding-contracts.md. When Verilator is installed it runs `verilator --lint-only -Wall` on the Verilog and SystemVerilog files this turn changed and reports WIDTH warnings only. It never blocks. Usage: lint-verilog.sh <agent>.

. "$(dirname "$0")/lib.sh"
ALP_AGENT="${1:-${ALP_AGENT:-claude}}"
alp_read_payload
alp_have_parser || exit 0
root="$(alp_repo_root "$(alp_cwd)")" || exit 0
alp_governed "$root" || exit 0
st="$(alp_state_dir "$root")" || exit 0
event="$(alp_field hook_event_name)"
[ -n "$event" ] || event="PostToolUse"
[ "$event" = "Stop" ] && exit 0

alp_turn_marker "$root" >/dev/null
files="$( { alp_turn_changed "$root"
  f="$(alp_field tool_input.file_path)"; [ -n "$f" ] && alp_relpath "$root" "$f"
} | grep -E '\.(v|sv)$' | LC_ALL=C sort -u)"
[ -n "$files" ] || exit 0

if ! alp_have verilator; then
  if [ ! -f "$st/verilator-missing" ]; then
    touch "$st/verilator-missing"
    alp_context "$event" "alp-and-agents: Verilator is not installed, so port widths in changed Verilog files are not checked mechanically. Check the width of every port at every connection by reading the code. This note appears once per clone."
  fi
  exit 0
fi

report=""
while IFS= read -r f; do
  [ -f "$root/$f" ] || continue
  h="$(git -C "$root" hash-object -- "$root/$f" 2>/dev/null)"
  if [ -f "$st/verilog.seen" ] && grep -qxF "$h" "$st/verilog.seen"; then continue; fi
  printf '%s\n' "$h" >> "$st/verilog.seen"
  w="$(cd "$root" && verilator --lint-only -Wall -Wno-fatal "$f" 2>&1 | grep -E '%Warning-WIDTH' | head -20)"
  [ -n "$w" ] && report="$report$w
"
done <<EOF
$files
EOF
[ -n "$report" ] || exit 0
alp_context PostToolUse "alp-and-agents, port widths: Verilator reports these WIDTH warnings in files changed this turn. Each one is a connection whose widths differ; fix it or say in the tracelog entry why it is intended:
$report"
exit 0
