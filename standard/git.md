# Git

Alp owns history. An agent reads the repository and edits the working tree, and Alp reviews, stages, commits and publishes. This file is the detail behind rules 1 to 3 of `standard.md`.

## Allowed

These run without asking, in any governed repository:

```
git status
git diff
git log
git show
git blame
git ls-files
git rev-parse
git check-ignore
git add -N <path>
```

Global options such as `-C <dir>`, `--no-pager` and `-c color.ui=never` are allowed in front of an allowed subcommand. `git -c alias.<name>=...` is blocked, because an inline alias can rename any forbidden subcommand.

`git add -N` (`--intent-to-add`) is allowed only on an explicit file path that the agent created or changed in the current turn. It records that the path exists without staging its content, which makes a new file visible in `git diff` for Alp's review. A directory, `.`, a glob, `-A`, `-u`, `-p`, `-f` and every other form of `git add` stay blocked.

## Forbidden

Everything not listed above is forbidden. The hook names these explicitly, so that the block message can point to the allowed alternative:

| Operation | Allowed alternative |
| --- | --- |
| `commit`, `commit --amend` | leave the change in the working tree and draft the commit message in the tracelog entry |
| `push`, `pull`, `fetch`, `remote`, `ls-remote`, `clone` inside the repo | ask Alp; work from the current checkout |
| `stash` (every subcommand) | leave the change in the working tree and describe it in the tracelog |
| `tag` | ask Alp |
| `rebase`, `reset`, `revert`, `merge`, `cherry-pick`, `am`, `apply --index` | describe the intended history change in the tracelog |
| `checkout`, `switch`, `branch`, `worktree` | stay on the current branch; read another branch with `git show <rev>:<path>` or `git diff <rev>` |
| `restore`, `checkout -- <path>`, `clean` | edit the file back by hand, or ask Alp |
| `config` | ask Alp |
| `gc`, `prune`, `reflog expire`, `update-ref`, `filter-branch`, `replace`, `notes` | ask Alp |
| any `gh` or `hub` command | ask Alp; draft the pull request or issue text in the tracelog entry |

Rule 1 in `standard.md` is an allowlist. Read-only commands outside it, such as `git grep`, `git ls-tree`, `git cat-file` and `git rev-list`, are blocked too. `ALP_GIT_READONLY_EXTRA` in `hooks/lib.sh` can open them, and it is empty until Alp decides otherwise.

## Hidden forms

The hook resolves these before it decides, and the tests cover each one: leading `VAR=value` assignments, `env`, `command`, `exec`, `nohup`, `time`, `nice`, `timeout`, `sudo`, `xargs` and `xcrun` wrappers, an absolute path such as `/usr/bin/git`, `sh -c`, `bash -lc` and `zsh -c` with the script recursed into, `eval`, `$(...)` and backticks, `find -exec`, command chaining with `;`, `&&`, `||`, `&`, pipes and newlines, a script piped into `sh`, `git -C <dir>`, `--git-dir` and `--work-tree`, git aliases from the repository's own config, and the oh-my-zsh git plugin aliases (`gc`, `gp`, `gsta` and the rest).

A script file that runs git internally, a Python or Node program that spawns git, or a direct write into `.git/` is outside what a command hook can see reliably. The hook scans interpreter one-liners (`python -c`, `node -e`, `perl -e`, `ruby -e`) for a forbidden git or gh call, and the GitHub ruleset is the backstop for the rest.

## .gitignore

Agents never edit `.gitignore`. Private material is hidden through `.git/info/exclude`, which the onboarding step writes after Alp approves the plan. In repos where `.gitignore` is an owner-controlled publication gate (epoch and DRAMdpnd ignore everything and release paths one by one), that gate stays Alp's alone.

## Conflicts found in the inputs

The rv32i-mla-dev `AGENTS.md` lets a cloud session commit on a `claude/<topic>` branch, push it and open a pull request. The laxity rule and this standard forbid both. The stricter rule wins, so a cloud session in a governed repo leaves its work in the working tree like a local one, and Alp moves it.

research-atlas forbids `git add` entirely, while this standard allows `git add -N` on a path edited in the turn. `git add -N` stays allowed, since it stages no content and only makes a new file visible to `git diff`; Alp can remove it from `hooks/lib.sh` with one line.
