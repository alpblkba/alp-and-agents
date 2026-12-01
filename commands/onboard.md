---
description: Audit a repository against the alp-and-agents standard, plan its migration, apply the plan after Alp approves it, and audit again.
argument-hint: "[path to repository, default: current directory]"
---

Onboard the repository at `$ARGUMENTS` (the current directory if empty) onto the alp-and-agents standard.

Follow the `onboard` skill in `${CLAUDE_PLUGIN_ROOT}/skills/onboard/SKILL.md` step by step: audit, plan, ask Alp to approve the plan and wait, apply the approved plan, re-audit. Nothing outside `private/audit/` changes on disk before Alp approves. A repository whose origin is not under alpblkba gets the audit only, marked not governed.

To generate `AGENTS.md` and `CLAUDE.md` during the apply step, run `"${CLAUDE_PLUGIN_ROOT}/sync.sh" <repo>`, which also lists both files in the repository's `.git/info/exclude`.

Write every text in this command following `${CLAUDE_PLUGIN_ROOT}/style/STYLE.md`, and finish with a tracelog entry.
