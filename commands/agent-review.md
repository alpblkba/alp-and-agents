---
description: Compare what agents actually ran in a governed repository with what their tracelog entries say, using Uber's ADR Sensor on the local session logs.
argument-hint: "[path to repository, default: current directory] [days, default: 14]"
---

Review agent sessions in the repository at the first argument of `$ARGUMENTS` (the current directory if empty) over the last N days (the second argument, 14 if empty). This command reads logs and writes one report; it changes nothing else.

1. Check that `adr-sensor` is installed (`command -v adr-sensor`). If it is not, say so, give the install line from `${CLAUDE_PLUGIN_ROOT}/standard/plugins.md`, and stop.
2. Create the export directory with `mktemp -d` outside the repository and restrict it with `chmod 700`. Export the sessions into it, once per source: `adr-sensor --source claude --output-format jsonl --output-dir <tmp>` and the same with `--source codex`. Add `--all-history` only when N is above 14.
3. Keep only the sessions whose working directory is inside the repository.
4. From those sessions, list:
   - every attempted command that rule 1 or 2 forbids, with the session, the time and whether the hook blocked it;
   - every turn that changed a file and has no tracelog entry in `private/tracelog/<agent>/` from the same time;
   - every tracelog entry that names a command or a result the session log does not show;
   - every network fetch, package install or subagent launch, so that rules 10 and 16 can be judged.
5. Write the findings to `private/audit/<YYYY-MM-DD>-agent-review.md`, each with the session id, the timestamp and the tool name it rests on.
6. Delete the export directory with `rm -rf <tmp>` once the report is written, also when an earlier step failed, and say in the report that it was deleted. The exported logs never go into the repository, the tracelog or the reply.

The exported logs hold source code, prompts, tool arguments and possibly secrets. The report therefore quotes no prompt text, no file content and no tool output. For a command it gives the command name and its git or gh subcommand, never the full argument list; anything that looks like a token, key, password or credential path is written as `[redacted]` under rule 18.

ADR Sensor cuts tool arguments and results at 1,000 characters and reads 14 days of logs by default. State both limits in the report next to any finding they could affect, and treat a missing match as "not found in the log", not as proof that something did not happen.

Write the report following `${CLAUDE_PLUGIN_ROOT}/style/STYLE.md`, and finish with a tracelog entry.
