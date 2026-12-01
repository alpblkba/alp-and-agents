---
name: style
description: Alp's writing contract. Use before writing or editing any text for Alp or in one of Alp's repositories, including chat replies, tracelog entries, code comments, commit message drafts, READMEs, reports, papers and emails, and before returning any such text, to run the pre-return scan.
---

# Style

Every piece of text you produce for Alp follows the writing contract in `${CLAUDE_PLUGIN_ROOT}/style/STYLE.md`. Read it in full the first time this skill loads in a session; it is long on purpose, since the goal is that you answer, write and document the way Alp does.

Before you write, decide the document type and its register from the contract's register section. While you write, keep every clause that carries a condition, mechanism, contrast or scope limit, and give each non-obvious step its purpose from the position before the step, as the neden and niçin section describes.

Before you return any text, run the pre-return scan at the end of the contract and fix every failed check silently. Do not mention the scan.

What you may assume about Alp is limited to `${CLAUDE_PLUGIN_ROOT}/about/alp.md` and the platform's own memory. Anything absent from both is unknown, and you say so instead of guessing.

In a governed repository a hook also checks the mechanical rules (dashes, arrows, banned phrases, question and title-case headings) on changed Markdown files and reports what it finds. Fix the lines it names without changing their meaning.
