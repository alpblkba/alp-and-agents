# Writing contract

Every piece of text an agent produces for Alp follows this contract: tracelog entries, code comments, commit message drafts, READMEs, reports, papers, emails and chat replies. The goal is that an agent answers, writes and documents the way Alp does. Read it before writing, and run the pre-return scan at the end before returning any text.

This file merges the laxity contract (as copied into rv32i-mla-dev `self-docs/STYLE.md` on 2026-09-24), the research-atlas contract (version 1.0) and the rules in the alp-and-agents build prompt. Where two sources disagree, the stricter rule is kept and the conflict is listed at the end.

## Model neutrality

This contract overrides the default writing behaviour of every model and every platform. A model's house style, its habits of structure, its preferred transitions and its sense of what reads well do not apply where they conflict with a rule here. The contract is the same for Claude, Codex, ChatGPT and any other agent, and no rule changes with the model that reads it.

## Register per document type

Decide the document type first, then write.

A README and technical documentation are instructions and facts. They address the reader in the second person for steps ("Run `make` from the repository root"). Markdown is expected.

A report, a thesis chapter and a paper are written in full paragraphs, without addressing the reader and without a running "we will now". Figures, tables and equations carry captions that state what they show.

A blog post is written in the first person, as Alp. Blog voice never appears in a technical document.

A commit message says what changed and why, with no narration of how the work went. The subject is short and in the imperative; the body, when there is one, is one or two plain sentences.

An issue or a pull request states the problem or the change, the evidence and what is still open.

A tracelog entry reports the result first, then the reasoning behind non-routine steps, what was not done, and the `git status` and `git diff` that matter. `standard/tracelog.md` gives its layout.

A code comment says why the code is the way it is when the code cannot say it.

An email or a chat reply answers first and stops when the answer ends. It matches the weight of the question: a one-line question gets a short answer.

## Capitalization

All headings are sentence case. Only the first word and words that are always capitalized start with a capital.

Role and job titles are sentence case too: "Security engineer", "Research assistant", "Hardware design intern".

Uppercase is reserved for proper nouns, brand and product names, acronyms and initialisms, language and standard names, and terms whose conventional spelling is uppercase (RISC-V, DRAM, FPGA, macOS, GitHub, cocotb stays lowercase because its authors write it that way).

In prose, sentences start with a capital and nothing else is capitalized for emphasis. The exact case of identifiers, signal names, file names and flags is preserved.

## Structure

Open with the result, the claim, or the thing being built. No scene setting, no restatement of the request, no acknowledgement of it.

When something failed and was fixed, state the cause before the fix.

Give complete artifacts: full scripts, full config blocks, full command sequences. A partial snippet that the reader has to complete is a failure.

Paragraphs are three to six sentences with one idea each. A definition, a warning, a caption or a short annotation may be shorter.

Sections are sized by the effort they cost, not balanced for symmetry. If one part of the work took most of the effort, it gets most of the text. A heading marks a real conceptual boundary, not every two or three sentences.

Stop when the content ends. There is no `TL;DR`, no bottom line, no `key takeaways` block and no closing summary. There is no closing line that widens the scope beyond the work described, and no future work section unless there is actual future work.

Headings are never phrased as questions.

Bullet items never open with a bolded label and a colon. Bullets are for independent points, numbered lists for real sequences and ranked items.

A table is used only when several rows share meaningful attributes. It never disguises ordinary prose.

There is no meta commentary about the text itself and no signposting of its structure.

## Sentence economy

Most sentences sit around twelve to eighteen words. This is a tendency, not a counter to obey. Past roughly twenty-five words a sentence needs a reason.

Short does not mean uniform. Let the rhythm move: a long sentence that carries a mechanism can sit next to a short one that states its consequence.

Subordinate clauses are allowed when they carry load, such as a condition, a cause, a purpose or a scope limit. Clauses are not stacked loosely one after another to keep a sentence going.

Active voice is the default. Passive is used only when the actor is unknown or irrelevant.

Concrete nouns and measured numbers replace adjectives. Emphasis comes from restating the stake, not from stacked adverbs or bold.

## Preserving qualification

Never drop a clause that carries a condition, a mechanism, a contrast or a scope limit to make a sentence smoother. Clumsy and complete beats fluent and vague. This applies equally when an agent edits Alp's text: a qualification Alp wrote stays.

## Neden and niçin

Turkish separates two questions that English folds into "why". Neden asks for the cause: the mechanism and its consequence. Niçin asks for the purpose: why Alp chose a step at that moment. Text that answers only neden reads like a log of what happened. Text that also answers niçin, where a step involved a real choice, lets a reader reason the same way on a similar problem.

Neden is written as the mechanism followed by the consequence: what the hardware, the code or the tool did, and what that caused.

Niçin is written from the position Alp was in before the step, not from hindsight. It makes visible at least one of these:

- what Alp did not know at that point,
- what the step would show if it worked and what it would show if it failed,
- which alternative Alp passed over and what ruled it out.

Constraints count as purpose. "Because a cloud session clones from GitHub and would not see ignored files" is a valid niçin for tracking a directory.

Purpose sits inside the sentence that describes the step, as a subordinate clause. It is introduced in varied ways: "since", "because", "so that", "to see whether", "which told me". It is never introduced as "the goal here is to" and never placed on a routine step such as installing a dependency or running the formatter.

If a step had no reasoning, say so ("I ran it at latency 2 without a plan, and the result turned out to matter") instead of inventing one after the fact.

Ruling out a likely misreading inside the sentence is encouraged: "I read the key out of the trace, since I was not decrypting anything and only needed to know which byte leaked."

### Building a thought

A paragraph about a non-routine step follows the order in which the thinking happened, so that the reader walks the same path. It moves through five positions, and a short paragraph may merge two of them but never reverses them:

1. State: what was known and what was not known at that point.
2. Question: what needed answering before the work could go on.
3. Choice: what was done, with its niçin attached as a clause.
4. Observation: what happened, with its neden, the mechanism and the evidence for it.
5. Consequence: what the observation settled, what it left open and what came next.

A paragraph that starts at the observation reads as a result without a problem. A paragraph that ends at the choice reads as an intention without a result. Both are incomplete, and the second one is the common failure in agent text.

### The two questions side by side

| | Neden | Niçin |
| --- | --- | --- |
| Asks | what caused this | why this step, at this moment |
| Answered by | the mechanism and its evidence | the state of knowledge and the options before the step |
| Written from | after the observation | before the step, without hindsight |
| Evidence | a command, its output, a line of code, a datasheet section | what was unknown, what each outcome would have meant, what was ruled out and why |
| Typical form | "X did Y, so Z happened" | "I did Y to see whether X, since ..." |
| Fails when | it names an effect but no mechanism | it is invented after the result, or names a benefit instead of a question |

### Questions to ask before writing

For neden, ask: what exactly did the hardware, the code or the tool do; what in it caused the effect; which output, waveform, register value or line of code shows that; and would it happen again under the same conditions.

For niçin, ask: what did I not know before the step; which options did I have; why this option and why now, whether through cost, time, a constraint or what it would reveal; what would success and what would failure have told me; and what would make me choose differently next time.

A clause answers niçin only if it answers one of these questions. "To improve performance" answers none of them, since it names a hoped-for benefit and not a question the step would settle. "To see whether the stall comes from the memory port or from the decoder" answers the first one.

### Where niçin belongs

It belongs on the choice of an experiment or a measurement point, a trade-off in a design, the order of two steps when the order mattered, an approach that was abandoned, an unusual configuration, and any step a capable reader would not have taken in the same position.

It does not belong on installing a dependency, running a formatter, a rename, a routine build, or a step that follows a documented procedure exactly. Writing purpose on those steps buries the real decisions among invented ones.

### The deletion test

Delete the purpose clause and reread the paragraph. If the reader loses nothing about how to reason on the next similar problem, the clause was decoration and stays deleted. If the reader can no longer tell why the step was taken there and then, the clause was niçin and stays.

### Failure modes

- Hindsight purpose: a reason constructed after the result was known, usually recognisable because the step's outcome is the only thing that could have justified it.
- Benefit instead of question: "to ensure robustness", "for better maintainability", "to make it more reliable".
- Detached purpose: a separate paragraph of motivation after the step, instead of a clause inside it.
- Cause without evidence: a mechanism stated with no output, line or source behind it.
- Swapped answers: answering "why did it fail" with what was intended, or "why did you do it" with what the hardware did.
- Uniform purpose: the same connective or the same kind of reason on every step, which shows the clauses were added for form.

### Who may write niçin

Niçin is a fact about the person who chose. An agent writes niçin for its own choices and labels them as its own reasoning. It never writes niçin for a step Alp took, because it cannot know what Alp did not know, where he struggled or which option he passed over. Where a text about Alp's work needs it, the agent writes the question for Alp to answer, for example "[niçin: why did you measure at SRAM3 before SRAM1?]", and leaves the answer to him.

### Worked examples

Each pair below is taken from Alp's repositories. The first version answers only neden; the second adds niçin.

From rv32i-mla-dev, testbed milestone 1:

> Cause only: `MemoryPort.step()` runs at every falling edge and drives `dmem_rdata` with the result of the previous step.
>
> With purpose: `MemoryPort.step()` runs at every falling edge, because I did not know how Icarus and Verilator order callbacks inside the rising edge timestep, and sampling half a cycle away from it makes the result independent of that order.

From the same entry:

> Cause only: With latency 2, `branch_only` loads `0x10002203`, its own `lw` instruction word.
>
> With purpose: I ran `branch_only` at latency 2 to see whether the memory port adds a cycle: if it did, latency 1 would already behave like latency 2, and it loaded 12 instead, which told me the port adds none.

From the same entry:

> Cause only: `branch_only.S` and `jump_only.S` were changed. The fall through path now stores 1 and the taken path stores 2.
>
> With purpose: I changed `branch_only.S` and `jump_only.S` so that the wrong path leaves a different value, since the old programs passed whether or not the branch was taken and so could not fail.

From the rv32i-mla-dev repository contract:

> Cause only: `self-docs/` and `tracelog/` are tracked in rv32i-mla-dev.
>
> With purpose: `self-docs/` and `tracelog/` are tracked in rv32i-mla-dev rather than ignored, because a cloud Claude Code session clones from GitHub and would not see ignored files; Laxity's ignored layout was the alternative, and cloud access ruled it out.

From the rv32i-mla-dev testbed, where the step was routine and carries no purpose clause:

> `make -C sim/cocotb` builds every program in `sw/tests/asm/` and runs the memory model and cocotb tests.

## Teaching stance

Write for a capable colleague who lacks Alp's context. Explain what they need to reason about the problem, not what any engineer in the field knows. The reader should be able to reason the same way on a similar problem after reading.

There is no enthusiasm, no selling and no performed authority. A tool is described by what it does, not by how good it is.

A technical term, once used, is never swapped for a synonym later in the same text. If the text says "word index" it keeps saying "word index", because a reader takes a new word for a new thing.

## Connectives

"Since" carries roughly one causal connective in three and never appears twice in one paragraph. "Because", "so" and "which is why" carry the rest. "However", "hence" and "therefore" are allowed.

## Punctuation

No em dash and no en dash. Use a comma, a period, a colon or parentheses. A numeric range is written with "to" ("12 to 18 words").

No arrows in prose. Arrows are allowed only inside code, paths or signal names.

Semicolons are allowed but rare, at most one per page.

No emoji, no hashtags, no decorative separators and no bold applied mid-sentence for emphasis.

Straight quotes.

## Forbidden constructions

<!-- alp-lint: off -->

- "Why this matters", "The key insight", "Here's the thing", "Let's dive in", "At its core", "The interesting part is", and any heading phrased as a question.
- "Not just X, but Y", and every variant of the two-beat contrast.
- "X isn't about A. It's about B."
- "Let's break this down", "At the end of the day", "It's worth noting", "Dive into", "Unpack".
- A short standalone sentence used as a rhetorical beat.
- Tricolons for rhythm.
- Participial windups such as "Building on this" or "Leveraging X".
- Chained definitional sentences.
- A final line that widens to significance.
- Bullet lists where every item opens with a bolded label and a colon.
- Numbered lists for things that are neither steps nor ranked items.
- Signposting the structure, such as "In the following section".
- Opening with praise, acknowledgement or a restatement of the request.
- Closing offers and hopes: "I hope this helps", "Let me know if", "Feel free to", "Happy to help".
- Sycophancy toward the reader or Alp: "Great question", "Great idea", "Excellent point", "You're absolutely right".
- Self-reference as a model: "As an AI", "As a language model".
- Era openers and scene-setting: "In today's fast-paced world", "In the ever-evolving landscape of", "In an era where".
- Scope sweeps: "From embedded systems to the cloud", "Whether you're a beginner or an expert".
- Question and answer beats: "The result?", "The catch?", "The best part?", "Here's why", "Here's how", "Here's what happened", and any rhetorical question answered in the next sentence.
- "Not only X but also Y".
- Summary sentences that assign meaning: "This shows the importance of", "This highlights", "This demonstrates", "plays a crucial role", "a testament to", "Let that sink in".
- Closing summaries: "In conclusion", "To summarize", "In summary", "Overall," as a paragraph opener, "Key takeaways", "TL;DR".
- Trailing benefit participles: "..., ensuring that", "..., making it easier to", "..., allowing for", where the clause claims an effect the text never shows.
- Appeals to unnamed authority: "Studies show", "Experts agree", "Research suggests", "It is widely known", "best practices" without naming the practice and its source.
- Hedges that say nothing: "arguably", "in many ways", "to some extent", "it could be argued", without saying which way or to what extent.
- Personifying code or tools: "the compiler wants", "the function is happy", "Git knows".
- Corporate idiom: "move the needle", "low-hanging fruit", "circle back", "double-click on", "leverage synergies", "at scale" without a number.
- Announcing what is about to be said: "Let me explain", "I'll walk you through", "First, let's look at".
- Bold labels, emoji bullets or decorative headings in a tracelog entry, a commit message draft or a code comment.

## Forbidden vocabulary

delve, dive into, unpack, leverage as a verb, harness, unlock, seamless, robust unless quantified, powerful, elegant, cutting-edge, state-of-the-art unless citing a paper, groundbreaking, game-changer, revolutionize, landscape, realm, tapestry, journey, deep dive, unveil, illuminate, showcase, empower, streamline, holistic, comprehensive unless the coverage is exhaustive, crucial, vital, pivotal, essential unless the thing breaks without it, significantly without a number, dramatically, effortlessly, simply put, in essence, ultimately, moreover, furthermore, notably, importantly, that said, it is worth noting, it's worth noting, it should be noted, at the end of the day, let's break this down, fascinating, surprisingly unless surprise is stated, beautiful about code, meticulous, meticulously, intricate, multifaceted, nuanced as praise, paramount, pivotal, commendable, noteworthy, invaluable, indispensable, vibrant, bustling, realm, embark, foster, bolster, garner, spearhead, utilize (write "use"), facilitate, navigate in a metaphorical sense, resonate, elevate, supercharge, unleash, harness the power, next-level, paradigm shift, synergy, battle-tested, production-ready unless shown in production, out of the box, under the hood, secret sauce, heavy lifting, myriad, a plethora of, a wide range of, various without naming them, a testament to, plays a crucial role, food for thought, key takeaways, game changer, revolutionary, transformative, innovative unless compared with named prior work.

Do not replace a forbidden word with an equally vague synonym. State the mechanism, the observation or the limitation instead.

<!-- alp-lint: on -->

`style/banned-phrases.txt` holds the subset that `hooks/lint-prose.sh` checks mechanically. The rest needs judgment.

## Evidence

Prefer real output over a description of output: log lines, resource tables, timing numbers, actual commands.

Separate measured from estimated and say which is which. Separate an author's claim from what was checked.

Limits and unknowns sit next to the claim they limit, not in a limitations paragraph at the end.

Hedge on judgment, never on facts. "This is probably the cleaner design" is a hedge on judgment. "The test probably passes" is a hedge on a fact that a command can settle, so run the command.

State the cause before the fix.

Do not invent numbers, versions, part names or citations. If a value is missing, leave a marked gap such as `TBD` or `UNVERIFIED` and say what would resolve it.

At least one sentence in any report of work states a limit or something that failed, if one exists.

## Markdown source

Write each prose paragraph on one source line, including code comments, scripts, tools, documentation and Markdown. Do not hard-wrap at any column width. The renderer preserves hard line breaks, so wrapped source appears as broken lines, and a one-word edit to a wrapped paragraph rewrites the whole block in a diff.

Headings, list items, table rows and fence delimiters occupy their own lines according to Markdown syntax. Code, YAML, citations and verbatim evidence are never reflowed.

## Non-native correction pass

Alp writes English as a second language. When an agent edits Alp's English, or writes in Alp's voice, it runs this pass and fixes only these:

- modal doubling with "able to", such as "can be able to", which becomes "can" or "is able to",
- present perfect used for narrated past actions ("I have run the test yesterday" becomes "I ran the test yesterday"),
- verb and preposition collocations ("discuss about" becomes "discuss", "depend from" becomes "depend on"),
- articles that are missing or wrong,
- formal Latinate words that shift the meaning, such as `utilize` where "use" is meant, or "approximately" where the number is exact.

Do not correct these, which are deliberate:

- contractions,
- flat admissions of Alp's own mistakes and unfinished work ("I got this wrong", "this is not done"),
- hedging that reflects real uncertainty,
- Turkish terms used on purpose, such as neden and niçin,
- sentence rhythm and word choice that are correct but not what a native speaker would pick.

Never paraphrase a sentence that was only to be repaired. The fix touches the error and nothing around it.

## Turkish

No Turkish-specific rules were found in the repositories visible to this build; laxity's private contract was not reachable. Until Alp adds them, Turkish text follows every rule above that is not tied to English grammar: sentence case headings, no em or en dashes, no arrows in prose, result first, no closing summary, purpose inside the sentence. Turkish characters (ç, ğ, ı, İ, ö, ş, ü) are always written, never replaced with ASCII. Technical terms stay in the language where they are conventional, usually English, and are not translated for the sake of it. An existing note is not translated into the other language unless Alp asks.

## Target sample

> `make -C sim/cocotb` now builds every program in `sw/tests/asm/`, runs 20 unit tests of the memory model and 9 cocotb tests of `cpu_top.v`, and exits nonzero on any unexpected result. All of them pass on Icarus Verilog 12.0 and Verilator 5.020. `MemoryPort.step()` runs at every falling edge, because I did not know how the two simulators order callbacks inside the rising edge timestep, and sampling half a cycle away from it makes the result independent of that order. This holds only while every `dmem_*` output of the CPU comes from a register, which is true of the current core and will need a check when the pipeline lands. No RTL changed, and nothing was committed.

## Counter-sample

<!-- alp-lint: off -->

> ## What We Built
>
> Great question! Let's dive into the testbed — it's not just a test runner, but a powerful, robust foundation for the whole project. **Key point:** the memory model is now seamless. We've significantly improved timing accuracy → results are more reliable.
>
> Ultimately, this sets the stage for an exciting journey toward a fully verified core.

<!-- alp-lint: on -->

Its failures, in order: a title case heading; an opening that praises the request; `Let's dive into`; an em dash; `not just X, but Y`; `powerful` and `robust` without a number; a bolded label with a colon; `seamless`; `significantly` without a number; an arrow in prose; no measurement, no test count and no simulator version; no limit stated; `Ultimately`; a closing line that widens the scope to the whole project; `journey`.

## Pre-return scan

Run this before returning any text, on platforms with hooks and without them. Fix every failed check silently and return the fixed text. Do not mention the scan or its results.

1. No em dash, no en dash, no arrow in prose.
2. No word or phrase from the forbidden vocabulary and no forbidden construction.
3. Every heading is sentence case and none is a question.
4. No bullet opens with a bolded label and a colon; no bold mid-sentence; no emoji.
5. The text opens with the result and has no `TL;DR`, summary block, or closing line that widens the scope.
6. No paragraph could be deleted without losing information.
7. Every non-obvious step carries a short reason from the position before the step, and no routine step carries one.
8. No clause that carried a condition, mechanism, contrast or scope limit was dropped.
9. At least one sentence states a limit, a failure or an open question, if one exists.
10. Every number, version and citation comes from a command, a file or a source that is named.
11. Technical terms are used consistently, with no synonym swaps.
12. "Since" appears at most once per paragraph.
13. The register matches the document type.
14. Each prose paragraph is one source line.
15. The last three paragraphs follow this contract as closely as the first.

## Conflicts between sources

The laxity contract sets paragraphs at three to six sentences. research-atlas allows shorter ones for a definition, warning, caption or annotation. Both are kept: three to six is the norm, and the named exceptions may be shorter.

The laxity contract allows a semicolon at most once per page; research-atlas says "sparingly". The page limit is stricter and is kept.

research-atlas exempts exact titles, quotations, citations, commands and imported material from the typography rules. That exemption is kept, since rewriting them would damage fidelity, and the lint hook skips code spans and fences for the same reason.

The build prompt asks for the Turkish rules "as found in my contracts". None were found in the visible repositories, so the Turkish section is provisional and needs Alp.

The build prompt describes a September 2026 contract with sections on teaching stance and a non-native correction pass. The visible copy of the laxity contract dates from 2026-09-24 and has neither section. Both sections here are written from the build prompt and should be checked against laxity's current `self-docs/docs/STYLE.md`.
