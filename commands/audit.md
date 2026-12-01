---
description: Audit a repository against the alp-and-agents standard and write the result to private/audit/, changing nothing else.
argument-hint: "[path to repository, default: current directory]"
---

Audit the repository at `$ARGUMENTS` (the current directory if empty) against the alp-and-agents standard.

Run step 1 of the `onboard` skill in `${CLAUDE_PLUGIN_ROOT}/skills/onboard/SKILL.md` and step 2 to write the migration plan, then stop. Do not apply anything. The only file you write in the target repository is `private/audit/<YYYY-MM-DD>.md`, plus the tracelog entry for this response.

Give each rule of `standard/standard.md` a verdict of pass, fail or not applicable with its evidence: the command and its output, or the file and line. Write the audit following `${CLAUDE_PLUGIN_ROOT}/style/STYLE.md`.

For rule 22, list the plugins, skills and MCP servers this machine would load in the repository and compare them with `${CLAUDE_PLUGIN_ROOT}/standard/plugins.md`. When `adr-discovery` is installed, run `adr-discovery --dry-run --json` and use its inventory; otherwise use `claude plugin list`, `~/.claude/skills/`, the repository's `.claude/` and `.mcp.json`, and `~/.codex/config.toml`. Report every entry not on the approved list as a finding, and say which source the inventory came from.
