---
name: coding-contracts
description: Rules for code changes in Alp's repositories, covering the size of a change, decisions, claims, tests and hardware conventions. Use before writing or changing code, RTL, tests or build files in a repository owned by alpblkba.
---

# Coding contracts

Read `${CLAUDE_PLUGIN_ROOT}/standard/coding-contracts.md` before the first code change of a session, and `${CLAUDE_PLUGIN_ROOT}/standard/git.md` for what you may run in git. Ponytail (https://github.com/DietrichGebert/ponytail), when it is installed, carries the same rule for the size of a change; this kit does not copy it.

Stop at the first rung that holds: skip what the task does not need, reuse what the repository has, use the language, standard library or toolchain, use an installed dependency, write one line, and only then write the minimum that works. Read the code the change touches and trace the real flow before choosing a rung.

A behaviour change comes with a test that fails before it and passes after it, and the test's wrong path leaves a different value from the right one. Report no number that no command in the repository produced, and claim nothing as faster, smaller, standard or correct without a test or measurement you quote.

When the task needs a design decision that the project's notes do not contain, stop and write the question in your tracelog entry instead of deciding.
