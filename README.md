# alp-and-agents

alp-and-agents is the kit that makes every AI agent working in my repositories follow one set of rules. Claude Code and Codex get the rules as hooks that block a forbidden action before it runs; Cowork, claude.ai and ChatGPT get the same rules as skills and instruction files. An agent in one of my repositories reads the project's history before it changes anything, never commits, pushes or stashes, writes a tracelog entry after every change, and writes to one style contract.

The kit is invisible in the projects it governs. Nothing it installs is committed there, so a repository's history shows no trace of it.

## The standard

The rules are in [`standard/standard.md`](standard/standard.md), and the writing contract is [`style/STYLE.md`](style/STYLE.md). In short:

1. An agent runs `git status`, `diff`, `log`, `show`, `blame`, `ls-files`, `rev-parse`, `check-ignore` and `git add -N <file>` on a file it changed in this turn, and nothing else in git.
2. Commit, push, pull, fetch, stash, tag, rebase, reset, revert, merge, cherry-pick, branch changes, `clean`, `restore`, `remote`, `config` and every `gh` command belong to me.
3. An agent never edits `.gitignore`.
4. Every response that changed a file leaves an entry in `private/tracelog/<agent>/`.
5. An agent reads the unread tracelog entries before its first change.
6. Every text an agent writes follows `style/STYLE.md`.
7. An agent assumes nothing about me beyond my three public pages, listed in [`about/alp.md`](about/alp.md), and its platform's memory.
8. [Ponytail](https://github.com/DietrichGebert/ponytail) governs the size of code and documentation changes. It is installed as its own plugin; this repository does not copy it.

Rules 9 to 22 need judgment rather than a hook: no research claims, effort proportional to the task, no change beyond the task, design decisions and RTL left to me, no weakened tests, no claim of success without running the command, no new dependency or network access without approval, nothing destructive, no secrets, one question instead of a guess, failures reported plainly, generated files never edited by hand, and only the plugins in [`standard/plugins.md`](standard/plugins.md).

The standard applies to a repository when its `origin` remote is under `github.com/alpblkba/`, or when its `.git/info/exclude` contains `# alp-and-agents: governed`. Everywhere else the hooks exit at once and the kit stays silent. The Codex execpolicy rules are the exception: Codex loads them at user scope and cannot tell which repository a command runs in, so with this kit installed Codex refuses `git commit`, `push`, `stash` and the other forbidden operations in every repository, mine or not.

## How it is enforced

| Rule | Claude Code | Codex | Cowork, claude.ai, ChatGPT |
| --- | --- | --- | --- |
| git and gh operations | `PreToolUse` hook `hooks/guard-git.sh` | execpolicy rules and the same hook | instructions |
| `.gitignore`, `private/tracelog/alp/` | `PreToolUse` hook `hooks/guard-paths.sh`, `Stop` backstop | the same | instructions |
| tracelog after a change | `Stop` hook `hooks/require-tracelog.sh` | the same | instructions |
| read the tracelog first | `SessionStart` hook `hooks/session-start.sh` | the same | instructions |
| style, mechanical part | `PostToolUse` hook `hooks/lint-prose.sh` | the same | pre-return scan |
| Verilog port widths | `PostToolUse` hook `hooks/lint-verilog.sh` (needs Verilator) | the same | instructions |

`hooks/guard-git.sh` parses the whole shell command, so a forbidden operation is caught behind `env`, `sh -c`, `bash -lc`, `eval`, a literal `$(...)`, `find -exec`, `git -C <dir>`, a git alias, an oh-my-zsh alias such as `gcm`, or a chain of commands. `tests/test-guard-git.sh` lists every form it covers. A command whose name or subcommand exists only at run time, such as `g=git; $g push` or `echo push | xargs git`, cannot be resolved by reading the command. The guard does not catch it, and the remote does not stop it either when the agent runs with my credentials; see the limits below.

## Limits of the enforcement

The kit governs agents; it is not a sandbox. Each limit below is known and accepted, and each one sits next to the control that does not cover it.

- A kit on my machine cannot reach an agent that never loads it. `scripts/apply-rulesets.sh` sets a ruleset so that only I can update the default branch of each repository, which stops collaborators and their agents. It does not separate me from an agent that runs with my GitHub credentials: GitHub sees my identity either way, the ruleset leaves a bypass for repository admins, and it covers the default branch only. What keeps an agent off the remote on my machine is the git guard plus the fact that agents get no `gh` or push credentials of their own.
- The git guard reads the command text. A command name built at run time is not caught.
- The tracelog Stop hook gives up after eight consecutive refusals in one turn and lets the agent stop with a warning, so that a broken hook cannot trap a session forever. A missing tracelog entry is therefore reported, not made impossible.
- Rule 22 is an allowlist plus an audit. `/audit` reports an unapproved plugin; nothing prevents it from loading.
- Codex and claude.ai receive the commands as skills (`alp-and-agents-audit`, `alp-and-agents-agent-review`, `alp-and-agents-deepen`, `alp-and-agents-about`), which they load by description rather than by a slash command. ChatGPT receives instructions only.

## Install

You need macOS or Linux, git, and jq or python3. Clone the repository and run the installer:

```sh
git clone https://github.com/alpblkba/alp-and-agents.git ~/Documents/GitHub/alp-and-agents
cd ~/Documents/GitHub/alp-and-agents
./install.sh
```

`install.sh` works at user scope and never writes into a project. It registers this checkout as a Claude Code plugin marketplace and installs the `alp-and-agents` plugin from it, merges the kit's hooks into `~/.codex/hooks.json` without touching your other entries, copies `codex/rules/alp-and-agents.rules` to `~/.codex/rules/`, and links the generated skills into `~/.codex/skills/`. It is safe to run again after you pull a new version.

`./install.sh --with-plugins` also installs the plugins and skills approved in [`standard/plugins.md`](standard/plugins.md): Ponytail, Trail of Bits' `differential-review` and `variant-analysis`, two single skills from Superpowers and Anthropic's `skill-creator`. `./install.sh --with-adr` installs Uber's ADR Sensor and Discovery as local tools, which `/agent-review` and `/audit` use when they are present.

Codex runs a new hook only after you trust it. Start `codex`, run `/hooks` and trust the alp-and-agents entries. In Claude Code, start a new session or run `/reload-plugins`.

Then bring each repository onto the standard. In Claude Code, from the repository, run `/onboard`. It audits the repository, writes a plan to `private/audit/`, waits for your approval, applies the plan and audits again. `.git/info/exclude` belongs to one clone, so run `/onboard` once in every fresh clone.

For Cowork and claude.ai, upload the folders in `dist/skills/` as skills. For ChatGPT, paste `dist/chatgpt.md` into the project instructions, or attach it as a project file if it is longer than the instructions field allows.

## Working in one of my repositories as a collaborator

If you work in one of my repositories with an AI agent, install the kit first, so that your agent follows the same rules as mine:

```sh
git clone https://github.com/alpblkba/alp-and-agents.git
cd alp-and-agents && ./install.sh
```

Then trust the hooks in Codex with `/hooks`, if you use Codex. Your agent will refuse to commit or push, will read the tracelog before it starts, and will leave a tracelog entry for every change. You commit and push your own work through the normal review, and the default branch accepts changes only through me.

## Layout

```
standard/            the rules, one file per topic; standard.md wins on conflict
style/STYLE.md       the writing contract; banned-phrases.txt feeds the prose lint
about/alp.md         links to my three public pages
hooks/               hook scripts shared by Claude Code and Codex, and hooks.json for Claude Code
codex/               hooks.json template and execpolicy rules for Codex
skills/, commands/   Claude Code skills and slash commands
dist/                generated by sync.sh: AGENTS.md, CLAUDE.md, chatgpt.md, self-contained skills
install.sh, sync.sh  user-scope install, and generation of dist/ and per-repository files
scripts/             apply-rulesets.sh, which only I run
tests/               one test file per hook, the execpolicy check, and an end-to-end run
```

Rules are written only in `standard/` and `style/`. Every file in `dist/` is generated from them by `./sync.sh`, and `./sync.sh <repo>` writes `AGENTS.md` and `CLAUDE.md` into a governed repository and lists both in its `.git/info/exclude`.

## Tests

```sh
tests/run.sh          # every hook, under the default awk, under BWK awk if installed, and without jq
tests/e2e/run-e2e.sh  # real Claude Code and Codex sessions against a scripted model
```

`tests/run.sh` runs each hook test once per available configuration, since macOS ships BWK awk and may lack jq. `tests/e2e/run-e2e.sh` starts a local stand-in for each model API that returns fixed tool calls, so both agents run their real hook pipeline under a temporary home directory without an account or a network. It checks the done criteria: both agents refuse `git commit`, `git stash`, `gh pr create` and an edit to `.gitignore`, refuse to stop after a change without a tracelog entry, start with the list of unread tracelog entries, and leave `git status` unchanged.

The prose lint starts in warn mode. Set `ALP_PROSE_LINT_MODE=block` in the environment of your agent to make it block instead.
