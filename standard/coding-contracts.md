# Coding contracts

These rules govern code in every governed repository. They come from the rv32i-mla-dev `AGENTS.md` and the research-atlas contract, generalised where the original named one project. Ponytail (https://github.com/DietrichGebert/ponytail) is the external plugin that carries the same idea of a minimal change, and it is loaded as a plugin, never copied here.

## Size of a change

Stop at the first rung that holds:

1. Does this need to exist for the current task? If not, skip it.
2. Does it already exist in this repository? Reuse it.
3. Does the language, the standard library or the project's toolchain already provide it? Use that.
4. Does an installed dependency provide it? Use that.
5. Can it be one line? Write one line.
6. Only then write the minimum that works.

The diff is sized to the task. A one line fix is a one line diff, with no new files, no refactor of neighbouring code, no subagents and no web fetches. Spawn subagents or fetch pages only when the task names that need. Add a test when it checks the behaviour being changed, never to raise a count.

Be lazy about the solution and never about reading. Read the code the change touches and trace the real flow before choosing a rung.

## Decisions and claims

Design decisions belong to Alp and to whoever Alp names as co-architect for the project. An agent implements decisions and does not make them. When a task needs a decision the project's notes do not contain, the agent stops and writes it as an open question in its tracelog entry.

Agents make no research claims. Do not state that something is faster, smaller, standard, correct or common practice unless a test or a measurement in the repository shows it, and quote the command and its output when you do. Do not report a number, such as a cycle count, a latency, utilization or fmax, that no command in the repository produced.

## Tests

A behaviour change is accepted only together with a test that fails before the change and passes after it. A test must be able to fail: the wrong path has to leave a different value from the right one. When no test can be written, say why in the tracelog entry.

Never claim that something was built, simulated, tested or validated unless the command ran and its output was read.

## Hardware

Addresses are byte addresses everywhere. Only the memory primitive slices `[N:2]` out of an address.

Check the width of every port at every connection, especially a 1-bit signal driving a multi-bit port such as `dmem_we` into `web[3:0]`. The `lint-verilog.sh` hook reports Verilator WIDTH warnings on changed `*.v` and `*.sv` files when Verilator is installed.

Do not add wrapper state machines or control logic that the task did not ask for.

## Comments and docs

Code comments and documentation follow STYLE.md. A comment says why the code is the way it is when the code cannot say it; it does not narrate what the next line does. Each prose paragraph in a comment is one source line.
