#!/bin/bash
# apply-rulesets.sh sets a GitHub ruleset on each of Alp's repositories so that only Alp, as the repository admin, can update or delete the default branch. Alp runs it; agents never do, since every gh command belongs to Alp. It is a dry run unless --apply is given.
#
# Usage: scripts/apply-rulesets.sh [--apply] [repo ...]
#   no repo names: every non-fork, non-archived repository owned by the authenticated user
#
# Rulesets on private repositories of a personal account need GitHub Pro or higher. The script reads the account's plan and reports each private repository it cannot protect instead of failing silently.

set -u
APPLY=0
if [ "${1:-}" = "--apply" ]; then APPLY=1; shift; fi
NAME="alp-and-agents: only the owner updates the default branch"

command -v gh >/dev/null 2>&1 || { echo "gh is not installed"; exit 1; }
command -v jq >/dev/null 2>&1 || { echo "jq is not installed"; exit 1; }
gh auth status >/dev/null 2>&1 || { echo "gh is not authenticated; run gh auth login"; exit 1; }

owner="$(gh api user --jq .login)"
plan="$(gh api user --jq '.plan.name // "unknown"')"
echo "account $owner, plan $plan"

if [ $# -gt 0 ]; then
  repos="$*"
else
  repos=""
  page=1
  while :; do
    batch="$(gh api "user/repos?affiliation=owner&per_page=100&page=$page" --jq '.[] | select(.fork | not) | select(.archived | not) | .name')"
    [ -n "$batch" ] || break
    repos="$repos $batch"
    page=$((page + 1))
  done
fi

body() {
  # Admins bypass the ruleset (repository role id 5 is admin), so the owner keeps pushing; everyone else, collaborators and their agents included, is refused.
  jq -n --arg name "$NAME" '{
    name: $name,
    target: "branch",
    enforcement: "active",
    conditions: { ref_name: { include: ["~DEFAULT_BRANCH"], exclude: [] } },
    bypass_actors: [ { actor_id: 5, actor_type: "RepositoryRole", bypass_mode: "always" } ],
    rules: [ { type: "update" }, { type: "deletion" }, { type: "non_fast_forward" } ]
  }'
}

protected=0; skipped=0; failed=0
for r in $repos; do
  info="$(gh api "repos/$owner/$r" --jq '[.private, .default_branch] | @tsv' 2>/dev/null)" || { echo "  ?  $r: cannot read repository"; failed=$((failed + 1)); continue; }
  private="$(printf '%s' "$info" | cut -f1)"
  branch="$(printf '%s' "$info" | cut -f2)"
  if [ "$private" = "true" ] && [ "$plan" = "free" ]; then
    echo "  -  $r: private on the free plan, rulesets need GitHub Pro; not protected"
    skipped=$((skipped + 1))
    continue
  fi
  existing="$(gh api "repos/$owner/$r/rulesets" --jq ".[] | select(.name == \"$NAME\") | .id" 2>/dev/null | head -1)"
  if [ "$APPLY" -eq 0 ]; then
    if [ -n "$existing" ]; then echo "  =  $r ($branch): ruleset $existing exists, would update"; else echo "  +  $r ($branch): would create ruleset"; fi
    continue
  fi
  if [ -n "$existing" ]; then
    out="$(body | gh api -X PUT "repos/$owner/$r/rulesets/$existing" --input - 2>&1)"
  else
    out="$(body | gh api -X POST "repos/$owner/$r/rulesets" --input - 2>&1)"
  fi
  if [ $? -eq 0 ]; then
    echo "  ok $r ($branch): protected"
    protected=$((protected + 1))
  else
    case "$out" in
      *"Upgrade to GitHub Pro"*|*"upgrade"*|*"403"*) echo "  -  $r: GitHub refused the ruleset, most likely the plan: $(printf '%s' "$out" | head -1)"; skipped=$((skipped + 1)) ;;
      *) echo "  !  $r: $(printf '%s' "$out" | head -1)"; failed=$((failed + 1)) ;;
    esac
  fi
done

[ "$APPLY" -eq 0 ] && echo "dry run; run again with --apply to change GitHub"
echo "protected $protected, not protected $skipped, errors $failed"
[ "$failed" -eq 0 ]
