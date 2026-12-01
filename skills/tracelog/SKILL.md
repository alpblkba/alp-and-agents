---
name: tracelog
description: How to read and write the tracelog in Alp's repositories. Use at the start of work in a repository that has private/tracelog/, before the first change, and at the end of every response that changed a file, to write the entry the Stop hook requires.
---

# Tracelog

The rules are in `${CLAUDE_PLUGIN_ROOT}/standard/tracelog.md`; this is the working procedure.

## Before the first change

Read every entry without a `[READ]` prefix in other agents' directories under `private/tracelog/`, newest first. The session start context lists them. After reading one, rename it by prefixing `[READ]` to its file name and change nothing else. Also read the latest entries in your own directory and Alp's notes in `private/tracelog/alp/`, which you never rename, edit or create.

## After a response that changed a file

Write `private/tracelog/<agent>/YYYY-MM-DDTHH-MM-SS_<slug>.md`, where `<agent>` is `claude` for Claude Code, Cowork and claude.ai, `codex` for Codex, and the agent's own lowercase name otherwise. Use the local time and a short lowercase slug joined by hyphens. Get the timestamp from `date +%Y-%m-%dT%H-%M-%S`.

The entry follows `${CLAUDE_PLUGIN_ROOT}/style/STYLE.md` and holds, in this order:

1. The result: what changed and what now works or still fails.
2. The reason for each non-routine step, written from the position before the step.
3. What was not done, what failed and every open question for Alp.
4. A commit message draft when the change is ready for Alp to commit.
5. `git status --short` and the parts of `git diff` you judge important, in fenced blocks. Run `git add -N <file>` first on a new file you created, so that it shows in `git diff`.

Then check the entry with the pre-return scan from STYLE.md. The Stop hook rejects a missing entry, a file name in another format and an entry without `git status` output.
