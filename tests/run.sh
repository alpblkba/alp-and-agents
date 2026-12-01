#!/bin/bash
# Runs every test file. The hook tests run once per available configuration: the default awk, BWK awk as shipped with macOS when `original-awk` is installed, and with jq hidden so the python3 fallback is exercised. Exits nonzero if any test failed.

cd "$(dirname "$0")" || exit 1
status=0
summary=""

run_set() {
  local label="$1" t out
  shift
  for t in test-guard-git.sh test-guard-paths.sh test-require-tracelog.sh test-session-start.sh test-lint-prose.sh test-lint-verilog.sh; do
    out="$(env "$@" /bin/bash "$t" 2>&1)" || status=1
    printf '%s\n' "$out" | grep -E '^  FAIL|^        '
    summary="${summary}[$label] $(printf '%s\n' "$out" | tail -1)
"
  done
}

run_set "awk=$(basename "$(command -v awk)")" ALP_AWK=awk
if command -v original-awk >/dev/null 2>&1; then run_set "awk=bwk" ALP_AWK=original-awk; fi
if command -v python3 >/dev/null 2>&1; then run_set "no jq" ALP_NO_JQ=1; fi

for t in test-execpolicy.sh test-sources.sh test-install.sh; do
  out="$(/bin/bash "$t" 2>&1)" || status=1
  printf '%s\n' "$out" | grep -E '^  FAIL|^  skip|^        '
  summary="$summary$(printf '%s\n' "$out" | tail -1)
"
done

printf '\n%s' "$summary"
[ $status -eq 0 ] && echo "all tests passed" || echo "some tests failed"
exit $status
