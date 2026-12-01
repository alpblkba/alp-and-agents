# Approved plugins and tools

This list is rule 22 of the standard. An agent session in a governed repository uses these plugins and skills and nothing else unless Alp approves an addition in the current conversation. `install.sh --with-plugins` installs the Claude Code and Codex entries, and `/audit` reports anything installed that is not on the list.

Each entry is here for one job, and none of them overrides the standard. Where a plugin's own instructions conflict with a rule in `standard/standard.md`, the rule wins: a plugin that suggests committing, opening a branch or spawning subagents for a small task is followed only up to that line.

## Plugins and skills

| Name | Source | Job | Platforms |
| --- | --- | --- | --- |
| alp-and-agents | this repository | the standard, hooks, style and tracelog | Claude Code, Codex |
| ponytail | `ponytail@ponytail` from https://github.com/DietrichGebert/ponytail | size of every change; `/ponytail-debt` collects deferred shortcuts | Claude Code, Codex |
| differential-review | `differential-review@trailofbits` from https://github.com/trailofbits/skills | security and correctness review of a diff before Alp commits it | Claude Code, Codex |
| variant-analysis | `variant-analysis@trailofbits` from https://github.com/trailofbits/skills | once a bug is found, finding the same pattern elsewhere in the code | Claude Code, Codex |
| systematic-debugging | the `skills/systematic-debugging` folder of https://github.com/obra/superpowers | reproduce, isolate and test a hypothesis before changing code | Claude Code |
| verification-before-completion | the `skills/verification-before-completion` folder of https://github.com/obra/superpowers | rule 15: run the command before claiming a result | Claude Code |
| skill-creator | `skill-creator@claude-plugins-official` | writing and testing the kit's own skills | Claude Code |

From Superpowers only the two skill folders are installed, not the plugin. The full plugin carries planning, branching and subagent workflows that conflict with rules 2, 10 and 12.

Every entry fetched from GitHub is pinned to a commit in `standard/plugins.lock`, so that what `install.sh` installs is the code Alp read and not whatever upstream holds that day. A pin starts with `reviewed` set to `no`, and `install.sh` warns until Alp has read that commit's hooks and scripts and set it to `yes`. Two entries cannot be pinned: `skill-creator` comes from Anthropic's official marketplace, whose name is reserved, and Codex has no documented way to pin a plugin marketplace, so the Codex copies of Ponytail and the Trail of Bits skills follow upstream.

The Trail of Bits skills are licensed CC BY-SA 4.0 and Superpowers is MIT. Neither is copied into this repository; `install.sh` fetches them into the user's own agent directories.

## Local tools

These are command-line tools, not plugins. They read logs and configuration on Alp's machine and never send anything over the network.

| Name | Source | Job |
| --- | --- | --- |
| adr-sensor | `Sensor/` of https://github.com/uber/ADR (Apache 2.0) | reads Claude Code and Codex session logs into one schema, used by `/agent-review` |
| adr-discovery | `Discovery/` of https://github.com/uber/ADR (Apache 2.0) | lists the AI tools, plugins, skills and MCP servers installed on the machine, used by `/audit` |

Both are optional. When they are missing, `/audit` falls back to `claude plugin list` and the Codex config, and `/agent-review` says it cannot run.

## Adding an entry

Alp adds a row here, with the job it does and why no existing entry does it. A plugin that writes hooks is read in full before it is added, since its hooks run with Alp's permissions.
