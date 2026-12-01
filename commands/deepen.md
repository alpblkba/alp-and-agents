---
description: Before acting on a task, say what a top professional in the field would do that the prompt does not ask for, then rewrite the prompt to ask for exactly that.
argument-hint: "<the task or prompt to deepen>"
---

Deepen this task before anyone works on it:

$ARGUMENTS

Do not start the task. Answer these, in prose and in this order, to `${CLAUDE_PLUGIN_ROOT}/style/STYLE.md`:

1. What a top professional in this field would do here that the prompt does not ask for. Name the concrete steps, not qualities.
2. The rawest material they would start from: the datasheet, the spec, the RTL, the trace, the measurement, the paper's artifact, the source rather than a summary of it.
3. Their methods and tools, by name.
4. What other than the agent or Alp would show that the result is right: a test that can fail, a golden model, a measurement on hardware, a reviewer, a reproduction of a published number.

Then rewrite the prompt so that it asks for exactly that, as one block Alp can paste. Keep every constraint from the original prompt, and say which ones you added. If the original task is already as deep as the field requires, say so in one sentence and return it unchanged.
