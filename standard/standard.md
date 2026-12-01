# The standard

There is one standard and no per-repo profiles. It applies to every repository whose `origin` remote is under `github.com/alpblkba/`, in SSH or HTTPS form, or whose `.git/info/exclude` contains the line `# alp-and-agents: governed`. It applies to every agent working in such a repository, including an agent that a human collaborator deploys there.

The detailed rules are in `standard/git.md`, `standard/tracelog.md`, `standard/coding-contracts.md` and `standard/knowledge-sharing.md` of alp-and-agents, and the writing contract is `style/STYLE.md`. Where a detail file and this file disagree, this file wins and the disagreement is a bug to report.

## Rules

1. Agents run local, read-mostly git operations only: `status`, `diff`, `log`, `show`, `blame`, `ls-files`, `rev-parse`, and `git add -N <path>` where `<path>` is a file the agent edited in the current turn.

2. Commit, push, pull, fetch, pull request, issue, stash (every subcommand), tag, rebase, reset, revert, merge, cherry-pick, checkout or switch to another branch, branch creation or deletion, `clean`, `restore --staged`, `remote`, `config`, and any `gh` command belong to Alp alone. Stash is forbidden even though it is local, since a stash hides work from both the tracelog and Alp.

3. Agents never edit `.gitignore`.

4. Every response that changed a file leaves a tracelog entry under `private/tracelog/<agent>/` (`claude`, `codex`, or the agent's name), named `YYYY-MM-DDTHH-MM-SS_<slug>.md`, written to STYLE.md, and carrying the `git status` and `git diff` output the agent judged important. The reader of an entry prefixes its filename with `[READ]`. `private/tracelog/alp/` holds only Alp's own learning notes and agents never write there.

5. An agent joining a project reads the unread tracelog entries before its first change.

6. Every piece of text an agent produces follows STYLE.md: tracelog entries, code comments, commit message drafts, READMEs, reports, papers, emails and chat replies.

7. Agents make no assumptions about Alp. They may use `about/alp.md` from this kit and the platform's own memory of Alp. Anything absent from both is unknown, and an unreachable source is reported as unreachable.

8. Ponytail principles (https://github.com/DietrichGebert/ponytail) apply to code and documentation in every governed repo. Ponytail stays an external plugin, and this kit never vendors or copies its content, since its license is not Alp's to redistribute.

## Invisibility

Nothing the kit installs into a governed project is committed there. Generated `AGENTS.md`, `CLAUDE.md` and the whole `private/` layer are listed in that clone's `.git/info/exclude`, which git reads like `.gitignore` but never commits. The project's history shows no trace of the kit.

## Where each rule is enforced

| Rule | Claude Code | Codex | Soft platforms |
| --- | --- | --- | --- |
| 1, 2 | `PreToolUse` hook `guard-git.sh` | execpolicy `forbidden` rules and `PreToolUse` hook `guard-git.sh` | instructions only |
| 3 | `PreToolUse` hook `guard-paths.sh`, `Stop` hook backstop | `PreToolUse` hook `guard-paths.sh`, `Stop` hook backstop | instructions only |
| 4 | `Stop` hook `require-tracelog.sh` | `Stop` hook `require-tracelog.sh` | instructions only |
| 5 | `SessionStart` hook `session-start.sh` | `SessionStart` hook `session-start.sh` | instructions only |
| 6 | `PostToolUse` hook `lint-prose.sh` for the mechanical part, skill `style` for the rest | `Stop` hook `lint-prose.sh`, `AGENTS.md` | skill or pasted instructions, pre-return scan |
| 7 | skill `style`, `about/alp.md` | `AGENTS.md` | skill or pasted instructions |
| 8 | Ponytail plugin, skill `coding-contracts` | Ponytail plugin, `AGENTS.md` | instructions only |

A client-side kit cannot force an agent that never loads it. The binding layer is the remote: only Alp commits and pushes, and `scripts/apply-rulesets.sh` sets a GitHub ruleset on each repository so that only Alp can update the default branch.
