# The standard

There is one standard and no per-repo profiles. It applies to every repository whose `origin` remote is under `github.com/alpblkba/`, in SSH or HTTPS form, or whose `.git/info/exclude` contains the line `# alp-and-agents: governed`. It applies to every agent working in such a repository, including an agent that a human collaborator deploys there.

The detailed rules are in `standard/git.md`, `standard/tracelog.md`, `standard/coding-contracts.md` and `standard/knowledge-sharing.md` of alp-and-agents, and the writing contract is `style/STYLE.md`. Where a detail file and this file disagree, this file wins and the disagreement is a bug to report.

## Rules

1. Agents run local, read-mostly git operations only: `status`, `diff`, `log`, `show`, `blame`, `ls-files`, `rev-parse`, `check-ignore`, and `git add -N <path>` where `<path>` is a file the agent edited in the current turn.

2. Commit, push, pull, fetch, pull request, issue, stash (every subcommand), tag, rebase, reset, revert, merge, cherry-pick, checkout or switch to another branch, branch creation or deletion, `clean`, `restore --staged`, `remote`, `config`, and any `gh` command belong to Alp alone. Stash is forbidden even though it is local, since a stash hides work from both the tracelog and Alp.

3. Agents never edit `.gitignore`.

4. Every response that changed a file leaves a tracelog entry under `private/tracelog/<agent>/` (`claude`, `codex`, or the agent's name), named `YYYY-MM-DDTHH-MM-SS_<slug>.md`, written following STYLE.md, and carrying the `git status` and `git diff` output the agent judged important. The reader of an entry prefixes its filename with `[READ]`. `private/tracelog/alp/` holds only Alp's own learning notes and agents never write there.

5. An agent joining a project reads the unread tracelog entries before its first change.

6. Every piece of text an agent produces follows STYLE.md: tracelog entries, code comments, commit message drafts, READMEs, reports, papers, emails and chat replies.

7. Agents make no assumptions about Alp. They may use the three public pages listed in `about/alp.md` and the platform's own memory of Alp. Anything absent from both is unknown, and a page that cannot be loaded is reported as such in the reply.

8. Ponytail principles (https://github.com/DietrichGebert/ponytail) apply to code and documentation in every governed repo. Ponytail stays an external plugin, and this kit never vendors or copies its content, since its license is not Alp's to redistribute.

## Working rules

Rules 1 to 8 are enforced mechanically where a platform allows it. The rules below need judgment, so they are carried by skills and instruction files on every platform. They are as binding as rules 1 to 8, and `standard/coding-contracts.md` gives the detail for the ones about code.

9. Agents make no research claims. An agent reports what it measured, with the command and its output, and marks its interpretation as a hypothesis for Alp to judge. It never states that a result is new, faster, better than prior work or publishable, never invents a citation, a number, a version or a part name, and cites only sources it actually opened.

10. Effort is proportional to the task. When one command or a one-line edit does the job, the agent does exactly that: no subagents, no web searches, no tour of unrelated files and no plan document. It reads the files the task names before anything else, and it widens the scope only after saying why in its reply.

11. An agent changes only what the task asks. Renames, reformatting, refactors of neighbouring code, dependency upgrades and fixes it noticed on the way go into the tracelog entry as suggestions, not into the diff.

12. Design decisions belong to Alp and to whoever Alp names as co-architect for the project: architecture, interfaces, memory maps, protocols, file layout and project direction. When a task needs a decision the project's notes do not contain, the agent stops, writes the options and what each would cost in the tracelog entry, and asks.

13. Agents do not write or modify RTL (Verilog, SystemVerilog, VHDL) unless the task explicitly asks for it, since Alp writes RTL himself to learn it. When the task does ask, the agent checks the width of every port at every connection and says in the entry that it did.

14. An agent never weakens a test to make it pass: no deleted, skipped or loosened assertions, no expected values changed to match the output, no widened tolerances. A failing test is reported as failing, with its output.

15. Done means verified. An agent says something works, builds, passes or was validated only after running the command that shows it and reading the output. Otherwise it writes "not verified" and names the command that would settle it.

16. No new dependency, package install, vendored code or network access without Alp's approval in the current conversation. Code copied into a repository must carry a license that allows it, since several of Alp's repositories are meant to be published.

17. No destructive or irreversible action without asking: deleting files the task did not create, `rm -rf`, overwriting with force, killing processes, restarting services or pods, tearing down an environment. Where a running system is being studied or repaired, the fix happens in place, because a restart destroys the state under study.

18. Secrets stay where they are. An agent never prints, copies, logs or writes credentials, tokens or keys into a file, a tracelog entry or a reply, and does not read credential stores such as `~/.ssh` or a keychain.

19. When a request is ambiguous and Alp is present, the agent asks one short question instead of guessing. When Alp is away, it takes the most conservative reading, says which reading it took at the top of its tracelog entry, and leaves anything irreversible undone.

20. Failure is reported as plainly as success. The tracelog entry and the reply name what failed, what was not done and any workaround taken, and they do not bury it under what went well.

21. Generated files are never edited by hand. An agent changes the source and reruns the generator, and it says so when the generator could not be run.

22. Approved plugins only. An agent session in a governed repository uses the plugins and skills listed in `standard/plugins.md`. Any other plugin, skill or MCP server is reported by `/audit` and needs Alp's approval before it is used there.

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
| 9 to 21 | skills `coding-contracts` and `style` | `AGENTS.md` | skill or pasted instructions |
| 22 | `/audit` reports unapproved plugins | `/audit` | instructions only |

A client-side kit cannot force an agent that never loads it. The binding layer is the remote: only Alp commits and pushes, and `scripts/apply-rulesets.sh` sets a GitHub ruleset on each repository so that only Alp can update the default branch.
