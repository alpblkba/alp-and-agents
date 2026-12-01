#!/bin/bash
# lint-verilog.sh: without Verilator it says so once per clone; with Verilator it reports WIDTH warnings only, for changed .v and .sv files. A stub verilator on PATH stands in for the real tool, so the test does not depend on what is installed.

. "$(dirname "$0")/lib.sh"
R="$(new_repo rv32i-mla)"
post() { run_hook lint-verilog.sh claude "$(payload PostToolUse "$R" tool_name Edit tool_input.file_path "$R/$1")"; }

NOV="$TMPROOT/nov"
mkdir -p "$NOV"
for t in git dirname basename cat mktemp tr cut sort comm sed grep rm touch mkdir head find jq python3 awk original-awk; do
  p="$(command -v $t)" && ln -s "$p" "$NOV/$t"
done

start_turn "$R"
printf 'module top(output [3:0] web, input we); assign web = we; endmodule\n' > "$R/top.v"
PATH="$NOV" post top.v
expect_out "missing Verilator is reported" "Verilator is not installed"
PATH="$NOV" post top.v
expect_no_out "and only once per clone"

STUB="$TMPROOT/stub"
mkdir -p "$STUB"
cat > "$STUB/verilator" <<'EOF'
#!/bin/sh
echo "%Warning-WIDTHEXPAND: top.v:1:46: Operator ASSIGNW expects 4 bits on the Assign RHS, but Assign RHS's VARREF 'we' generates 1 bits."
echo "%Warning-UNUSEDSIGNAL: top.v:1:1: Signal is not used"
EOF
chmod +x "$STUB/verilator"
printf '// changed\n' >> "$R/top.v"
PATH="$STUB:$PATH" post top.v
expect_out "WIDTH warning reported" "Warning-WIDTHEXPAND"
if printf '%s' "$OUT" | grep -q UNUSEDSIGNAL; then bad "other warnings filtered"; else ok "other warnings filtered"; fi

printf 'x\n' > "$R/notes.txt"
run_hook lint-verilog.sh claude "$(payload PostToolUse "$R" tool_name Edit tool_input.file_path "$R/notes.txt")"
PATH="$STUB:$PATH" post notes.txt
expect_no_out "non-Verilog change is ignored"

finish
