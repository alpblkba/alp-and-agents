---
name: onboard
description: Audit a repository against the alp-and-agents standard and bring it onto the standard after Alp approves a plan. Use when Alp runs /onboard or /audit, or asks whether a repository follows the standard, where its private layer or tracelog lives, or what moving it onto the kit would change.
---

# Onboard

Onboarding has four steps, and nothing changes on disk before Alp approves the plan. `/audit` runs steps 1 and 2 and applies nothing. The standard is `${CLAUDE_PLUGIN_ROOT}/standard/standard.md`.

## 1. Audit

Write `private/audit/<YYYY-MM-DD>.md` in the target repository (create `private/audit/` if needed; it is the only write before approval, and it sits under `private/`). For each rule of `standard/standard.md` give pass, fail or not applicable, and the evidence: the command you ran and its output, or the file and line. Check at least:

- Whether the repository is governed: the `url` under `[remote "origin"]` in the file printed by `git rev-parse --git-path config` points to `github.com/alpblkba/` (read it with `cat` or `grep`, since `git remote` and `git config` are outside the read-only set), or `.git/info/exclude` already carries the line `# alp-and-agents: governed`. If neither holds, mark the repository not governed, audit only, and stop after step 1.
- `.git/info/exclude`: the governed marker `# alp-and-agents: governed` and the entries for `private/`, `AGENTS.md` and `CLAUDE.md`.
- Existing `AGENTS.md`, `CLAUDE.md`, `STYLE.md` and other rule files, tracked or not (`git ls-files`, `ls -a`), with their last commit date.
- Where tracelog, self-docs and status files live, and whether they are tracked, ignored through `.gitignore`, or excluded through `.git/info/exclude` (`git check-ignore -v <path>`).
- Private material that is tracked, or that is hidden only through `.gitignore`.
- Whether `.gitignore` is an owner-controlled publication gate (an ignore-everything file with explicit releases), which the plan must leave untouched.
- Ponytail: `.claude/settings.json` `enabledPlugins`, and any Codex plugin configuration.
- Agent co-author trailers in past commits: `git log --format=%B | grep -iE 'co-authored-by:.*(claude|codex|openai|anthropic|copilot)'`.
- Whether the default branch has a ruleset, if `gh` is authenticated for Alp; otherwise record it as unknown, since agents do not run `gh`.

## 2. Plan

Append the migration plan to the audit file: every move as `from` and `to`, every line to add to `.git/info/exclude`, every generated file (`AGENTS.md` and `CLAUDE.md` from `${CLAUDE_PLUGIN_ROOT}/sync.sh <repo>`), and every decision you cannot make alone, such as a tracked private layer that cloud sessions need. Ask Alp to approve the plan, and wait.

## 3. Apply after approval

Apply the approved plan in one pass. Move untracked and excluded files with plain `mv`, keeping file names, so legacy tracelog names stay as they are. Leave moves of tracked files in the working tree for Alp to stage and commit, and list them in the tracelog entry. Write the governed marker and every exclude entry into `.git/info/exclude`. Never touch `.gitignore`, and never run `git mv`, `git rm` or any other staging command.

## 4. Re-audit

Run step 1 again into the same audit file under a heading for the re-audit. Every rule must pass; anything still failing is recorded as an open item for Alp. Write the tracelog entry for the onboarding.
