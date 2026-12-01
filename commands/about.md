---
description: Look up a fact about Alp on his three public pages, cite the page, and leave anything not found as unknown.
argument-hint: "[what you need to know about Alp]"
---

Answer `$ARGUMENTS` from the pages listed in `${CLAUDE_PLUGIN_ROOT}/about/alp.md` and from your platform's own memory of Alp, and from nothing else.

Open only the page that can answer the question: the personal site for projects, posts and the CV, GitHub for repositories, LinkedIn for education and work history. Cite the URL for every fact you use. If the page cannot be loaded or does not contain the answer, say so in one sentence and leave the fact open. Do not search the web for Alp, do not infer, and do not write the answer into `about/alp.md`, which holds links only.

Write the answer following `${CLAUDE_PLUGIN_ROOT}/style/STYLE.md`.
