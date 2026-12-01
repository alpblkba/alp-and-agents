#!/bin/bash
# SessionStart hook for rule 5: adds a short summary of the standard and the list of unread tracelog entries to the agent's context, newest first and capped so that the context stays small. Usage: session-start.sh <agent>.

. "$(dirname "$0")/lib.sh"
ALP_AGENT="${1:-${ALP_AGENT:-claude}}"
alp_read_payload
alp_have_parser || exit 0
root="$(alp_repo_root "$(alp_cwd)")" || exit 0
alp_governed "$root" || exit 0
alp_turn_begin "$root"

tl="$root/private/tracelog"
max_unread=15

newest_first() {
  # Reads paths on stdin and sorts them by file name without the [READ] prefix, newest first. File names start with a timestamp, so no stat call is needed.
  while IFS= read -r f; do
    n="$(basename "$f")"
    n="${n#\[READ\]}"
    printf '%s\t%s\n' "$n" "$f"
  done | LC_ALL=C sort -r | cut -f2-
}

unread=""
own=""
alp_notes=""
if [ -d "$tl" ]; then
  unread="$(find "$tl" -mindepth 2 -maxdepth 2 -type f -name '*.md' ! -name '\[READ\]*' ! -path "$tl/alp/*" ! -path "$tl/$ALP_AGENT/*" 2>/dev/null | newest_first)"
  own="$(find "$tl/$ALP_AGENT" -mindepth 1 -maxdepth 1 -type f -name '*.md' 2>/dev/null | newest_first | head -3)"
  alp_notes="$(find "$tl/alp" -mindepth 1 -maxdepth 1 -type f -name '*.md' 2>/dev/null | newest_first | head -5)"
fi

n_unread="$(printf '%s\n' "$unread" | grep -c .)"
rel() { sed "s|^$root/||"; }

ctx="This repository is governed by the alp-and-agents standard ($ALP_KIT_DIR/standard/standard.md, writing contract $ALP_KIT_DIR/style/STYLE.md). The agent name for the tracelog is $ALP_AGENT.
Git: only status, diff, log, show, blame, ls-files, rev-parse and \`git add -N <file>\` on a file changed in this turn run here; commit, push, stash, branch changes, every other git operation and every gh command belong to Alp, and hooks block them. Agents never edit .gitignore.
Tracelog: every response that changes a file ends with an entry in private/tracelog/$ALP_AGENT/YYYY-MM-DDTHH-MM-SS_<slug>.md, written following STYLE.md, with the git status and git diff output that matters. The Stop hook enforces it. private/tracelog/alp/ holds Alp's notes and is read-only for agents.
Text: every reply, comment and document follows STYLE.md and its pre-return scan. Nothing about Alp is assumed beyond $ALP_KIT_DIR/about/alp.md and the platform's memory. Ponytail governs the size of code changes."

if [ "$n_unread" -gt 0 ]; then
  ctx="$ctx

$n_unread unread tracelog entries from other agents. They are read before the first change, and each one is renamed with the [READ] prefix after reading, nothing else changed:
$(printf '%s\n' "$unread" | head -$max_unread | rel)"
  if [ "$n_unread" -gt "$max_unread" ]; then
    ctx="$ctx
and $((n_unread - max_unread)) older ones in private/tracelog/."
  fi
else
  ctx="$ctx

No unread tracelog entries from other agents."
fi
if [ -n "$own" ]; then
  ctx="$ctx

Latest entries from this agent's earlier sessions, for continuity:
$(printf '%s\n' "$own" | rel)"
fi
if [ -n "$alp_notes" ]; then
  ctx="$ctx

Alp's latest notes (read them, never rename them):
$(printf '%s\n' "$alp_notes" | rel)"
fi
if [ ! -d "$tl" ]; then
  ctx="$ctx

private/tracelog/ does not exist yet. The first entry creates private/tracelog/$ALP_AGENT/; if private/ is not yet listed in .git/info/exclude, the entry says so and Alp runs /onboard."
fi

alp_context SessionStart "$ctx"
exit 0
