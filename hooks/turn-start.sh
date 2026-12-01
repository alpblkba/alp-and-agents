#!/bin/bash
# UserPromptSubmit hook: records when the turn started and which paths were already dirty, so that the Stop hook and `git add -N` can tell what this turn changed. Prints nothing. Usage: turn-start.sh <agent>.

. "$(dirname "$0")/lib.sh"
ALP_AGENT="${1:-${ALP_AGENT:-claude}}"
alp_read_payload
alp_have_parser || exit 0
root="$(alp_repo_root "$(alp_cwd)")" || exit 0
alp_governed "$root" || exit 0
alp_turn_begin "$root"
exit 0
