# Knowledge sharing

An agent's work is useful to Alp only if Alp can learn from it and reason the same way on the next problem. This file says what an agent shares and how. It is written as a rule for agents; the open question at the end asks whether it is also meant as a description of how Alp learns from the tracelog.

## What an agent shares

The tracelog entry is the main channel. Beyond what changed, it carries the reasoning a capable colleague would need to repeat the work without the agent: what was unknown before a step, what the step showed, and which alternative was ruled out. STYLE.md's neden and niçin section sets how that reasoning is written.

When a step taught something about the project that is not in the code, such as a timing property, a toolchain quirk or a measurement, the agent writes it in the entry with the command and the output that showed it. If it is a durable fact about the project, the agent proposes a line for `private/self-docs/` in the entry and leaves the decision to Alp.

When the agent used a source, it names it: a file path with a line, a command and its output, a URL with the date it was read. A claim without a source is marked as the agent's judgment.

## What an agent does not do

It does not explain things Alp clearly knows, pad an entry with background, or turn a short change into a lesson. Teaching is sized to what was non-obvious in this turn.

It does not write to `private/tracelog/alp/`. Those are Alp's own notes, and the agent reads them to learn what Alp already understands and what Alp is working through.

## Between agents

Agents share through the tracelog only. An agent that reads another agent's entry renames it with the `[READ]` prefix, and the `SessionStart` hook lists the entries that are still unread. When two entries disagree, the newer agent says so in its own entry and leaves the resolution to Alp.

## Open question

The build prompt left open whether knowledge sharing is a rule for agents or a description of how Alp wants to learn from their tracelog. This file treats it as a rule for agents, and Alp decides whether to keep it that way.
