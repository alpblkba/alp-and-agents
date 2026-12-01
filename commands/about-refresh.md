---
description: Rebuild about/alp.md from Alp's public pages only, with the URL and the read date on every line.
---

Rebuild `${CLAUDE_PLUGIN_ROOT}/about/alp.md` from these three public sources and nothing else:

- https://alpblkba.dev
- https://github.com/alpblkba (the profile, the pinned repositories and the public repositories)
- https://www.linkedin.com/in/alpblkba

Fetch each page now. Every fact you write cites the URL it came from and today's date. If a source is down, refuses the request or sits behind a login wall, record it as unreachable on today's date and leave its facts out; do not fill the gap from your memory, from search results or from any other site. Include no private repository, no contact detail beyond what the pages show publicly, and nothing you inferred.

Keep the file's structure: a sources table with the read date and status of each source, then the facts grouped by source. Write it to `${CLAUDE_PLUGIN_ROOT}/style/STYLE.md`. Show Alp the diff and stop; Alp reviews and commits it, since the file is public.
