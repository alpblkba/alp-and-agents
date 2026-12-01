# Tracelog

The tracelog is how agents hand work to each other and to Alp. Every response that changed a file leaves one entry, and every agent that joins a project reads the unread entries before its first change. This file is the detail behind rules 4 and 5 of `standard.md`.

## Layout

```
private/
├── tracelog/
│   ├── claude/   entries written by Claude Code, Cowork and claude.ai
│   ├── codex/    entries written by Codex
│   ├── <agent>/  any other agent, under its own lowercase name
│   └── alp/      Alp's own learning notes; agents read, never write
├── self-docs/    project notes agents may read and, when asked, update
└── audit/        onboarding audits, one file per run
```

`private/` is listed in `.git/info/exclude` of every governed clone. It is never committed and never listed in `.gitignore`.

## Entry

The filename is `YYYY-MM-DDTHH-MM-SS_<slug>.md`, with the local time at which the entry was written and a short lowercase slug joined by hyphens, for example `2026-11-30T21-04-17_bram-latency-test.md`. Each entry carries, in this order and without headings that exist only to fill a template:

1. One opening paragraph with the result: what changed and what now works or still fails.
2. Why each non-routine step was taken, written to the neden and niçin section of STYLE.md.
3. What was not done, what failed and every open question for Alp.
4. A commit message draft, when the change is ready for Alp to commit.
5. The `git status --short` output and the parts of `git diff` the agent judged important, in fenced blocks. A new file that is not yet tracked shows in `git diff` only after `git add -N <path>`.

The entry follows STYLE.md like any other text. Paragraphs are one source line each.

## Reading

An agent that joins a project reads every entry without a `[READ]` prefix in another agent's directory, newest first, before its first change. When it has read an entry, it renames the file by prefixing `[READ]` and changes nothing else. It also reads the most recent entries in its own directory, since a new session does not remember the last one, and the notes in `alp/`, which it never renames.

The `SessionStart` hook injects the list of unread entries, so the agent does not have to search for them.

## Mechanics

A `UserPromptSubmit` hook records the start of each turn in the clone's git directory (`.git/alp-and-agents/`), together with the content hash of every dirty path. The `Stop` hook compares the working tree with that snapshot. If any path outside `private/tracelog/` changed during the turn and no entry in `private/tracelog/<agent>/` is newer than the turn start, the agent cannot stop until it writes one. A turn that changed no file needs no entry.

## Conflicts found in the inputs

rv32i-mla-dev names entries `YYYYMMDDTHHMMSSZ-<slug>.md` in UTC and keeps a 400 character `CANONICAL_STATUS.md` per agent. This standard uses `YYYY-MM-DDTHH-MM-SS_<slug>.md` and drops the per-agent status file, because the prompt that defines the standard names that format and no status file. Existing entries keep their names; onboarding moves them under `private/tracelog/` without renaming.

rv32i-mla-dev lets an agent rename files in `tracelog/alp/` with a `[READ]` prefix. This standard forbids every write in `alp/`, which is the stricter rule.
