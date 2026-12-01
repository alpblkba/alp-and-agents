---
name: knowledge-sharing
description: How to pass on what a piece of work taught, so that Alp and the next agent can reason the same way. Use when writing a tracelog entry, a report or an explanation after work that involved a non-obvious finding, a measurement, a dead end or a choice between alternatives.
---

# Knowledge sharing

The rules are in `${CLAUDE_PLUGIN_ROOT}/standard/knowledge-sharing.md`.

Share what was non-obvious in this piece of work and nothing more: what you did not know before a step, what the step showed, and which alternative you ruled out and why. Write it as `${CLAUDE_PLUGIN_ROOT}/style/STYLE.md` describes in its neden and niçin and teaching stance sections, for a capable colleague who lacks the context.

Name the source of every fact you pass on: a file and line, a command with its output, or a URL with the date you read it. Mark your own judgment as judgment.

When the work taught a durable fact about the project, propose a line for `private/self-docs/` in your tracelog entry and leave the decision to Alp. Never write to `private/tracelog/alp/`; read it to learn what Alp already knows and is working through.
