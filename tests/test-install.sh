#!/bin/bash
# Runs install.sh against a throwaway HOME and CODEX_HOME, with claude and codex absent from PATH, and checks that a malformed ~/.codex/hooks.json is left byte-for-byte unchanged and that the run exits nonzero instead of printing "Done.".

cd "$(dirname "$0")/.." || exit 1
KIT="$PWD"
pass=0
fail=0
ok() { pass=$((pass + 1)); printf '  ok    %s\n' "$1"; }
bad() { fail=$((fail + 1)); printf '  FAIL  %s\n' "$1"; [ -n "${2:-}" ] && printf '        %s\n' "$2"; }

if ! command -v jq >/dev/null 2>&1 && ! command -v python3 >/dev/null 2>&1; then
  printf 'test-install.sh: 0 passed, 0 failed (skipped: neither jq nor python3)\n'
  exit 0
fi

tmp="$(mktemp -d -t alp-install-test.XXXXXX)" || exit 1
trap 'rm -rf "$tmp"' EXIT

# A PATH with the basic tools but without claude, codex, verilator or uv.
bin="$tmp/bin"
mkdir -p "$bin"
for t in bash sh env awk sed grep cat cp mv rm mkdir mktemp date tr cut head tail wc touch chmod ln dirname basename readlink printf sort uniq find jq python3 git; do
  p="$(command -v "$t" 2>/dev/null)" && ln -s "$p" "$bin/$t"
done

run_install() {
  # run_install <home> [args...]: prints the exit code on the last line.
  local h="$1"; shift
  HOME="$h" CODEX_HOME="$h/.codex" PATH="$bin" /bin/bash "$KIT/install.sh" "$@" > "$h.out" 2>&1
  echo $?
}

# 1. Malformed hooks.json: left unchanged, nonzero exit, no "Done."
h1="$tmp/home1"
mkdir -p "$h1/.codex"
printf '{ "hooks": [ this is not json' > "$h1/.codex/hooks.json"
cp "$h1/.codex/hooks.json" "$tmp/before.json"
rc="$(run_install "$h1")"
if cmp -s "$tmp/before.json" "$h1/.codex/hooks.json"; then ok "malformed hooks.json is left unchanged"; else bad "malformed hooks.json is left unchanged" "size now $(wc -c < "$h1/.codex/hooks.json")"; fi
if [ "$rc" != 0 ]; then ok "malformed hooks.json makes install.sh exit nonzero ($rc)"; else bad "malformed hooks.json makes install.sh exit nonzero" "exit 0"; fi
if grep -q '^Done\.' "$h1.out"; then bad "no Done. after a failed step" "$(tail -3 "$h1.out")"; else ok "no Done. after a failed step"; fi
if grep -q 'could not merge hooks' "$h1.out"; then ok "the failure names the hooks merge"; else bad "the failure names the hooks merge" "$(grep FAILED "$h1.out" | head -2)"; fi

# 2. Valid existing hooks.json with a foreign hook: merged, foreign hook kept, valid JSON.
h2="$tmp/home2"
mkdir -p "$h2/.codex"
printf '{"hooks":{"Stop":[{"hooks":[{"type":"command","command":"echo mine"}]}]}}\n' > "$h2/.codex/hooks.json"
run_install "$h2" >/dev/null
if python3 -c 'import json,sys; json.load(open(sys.argv[1]))' "$h2/.codex/hooks.json" 2>/dev/null || jq -e . "$h2/.codex/hooks.json" >/dev/null 2>&1; then ok "merged hooks.json is valid JSON"; else bad "merged hooks.json is valid JSON"; fi
if grep -q 'echo mine' "$h2/.codex/hooks.json"; then ok "a foreign hook survives the merge"; else bad "a foreign hook survives the merge"; fi
if grep -q 'ALP_AND_AGENTS=1' "$h2/.codex/hooks.json"; then ok "the kit's hooks are merged in"; else bad "the kit's hooks are merged in"; fi

# 3. project_doc_max_bytes is inserted before any table, and only once.
printf '[profiles.x]\nmodel = "y"\n' > "$h2/.codex/config.toml"
run_install "$h2" >/dev/null
run_install "$h2" >/dev/null
first_key="$(grep -v '^#' "$h2/.codex/config.toml" | grep -v '^$' | head -1)"
case "$first_key" in project_doc_max_bytes*) ok "project_doc_max_bytes sits before the first table" ;; *) bad "project_doc_max_bytes sits before the first table" "first line: $first_key" ;; esac
n="$(grep -c '^project_doc_max_bytes' "$h2/.codex/config.toml")"
[ "$n" = 1 ] && ok "project_doc_max_bytes is written once across two runs" || bad "project_doc_max_bytes is written once across two runs" "found $n"

printf 'test-install.sh: %s passed, %s failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
