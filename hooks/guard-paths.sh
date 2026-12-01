#!/bin/bash
# PreToolUse guard for rule 3 and for private/tracelog/alp/: blocks a file tool, an apply_patch call or a shell command that would write, move or delete `.gitignore` or anything under `private/tracelog/alp/` in a governed repository. Usage: guard-paths.sh <agent>, with the hook payload on stdin.

. "$(dirname "$0")/lib.sh"
ALP_AGENT="${1:-${ALP_AGENT:-claude}}"
alp_read_payload
alp_have_parser || exit 0

cwd="$(alp_cwd)"

check_path() {
  # check_path PATH blocks when PATH is a .gitignore or lies under private/tracelog/alp/ of a governed repository.
  local p="$1" full dir root rel
  [ -n "$p" ] || return 0
  case "$p" in /*) full="$p" ;; *) full="$cwd/$p" ;; esac
  dir="$(dirname "$full")"
  while [ ! -d "$dir" ] && [ "$dir" != "/" ]; do dir="$(dirname "$dir")"; done
  root="$(alp_repo_root "$dir")" || root="$(alp_repo_root "$cwd")" || return 0
  alp_governed "$root" || return 0
  rel="$(alp_relpath "$root" "$full")" || rel="$p"
  case "$rel" in
    .gitignore|*/.gitignore)
      alp_block_tool 3 "agents never edit \`$rel\`. To keep a file out of git, list it in your tracelog entry and Alp adds it to \`.git/info/exclude\` or \`.gitignore\`." ;;
    private/tracelog/alp/*|private/tracelog/alp)
      alp_block_tool 4 "\`private/tracelog/alp/\` holds Alp's own notes, and agents never write, rename or delete there. Write your entry in \`private/tracelog/$ALP_AGENT/\`." ;;
  esac
  return 0
}

# File tools: Write, Edit, MultiEdit and NotebookEdit in Claude Code, and any tool whose input names a path.
for key in tool_input.file_path tool_input.notebook_path tool_input.path; do
  check_path "$(alp_field "$key")"
done

# apply_patch bodies, wherever they sit in the tool input and whether they arrive as a tool call or inside a shell heredoc.
patch_paths="$(alp_strings tool_input | sed -n -e 's/^\*\*\* Add File: //p' -e 's/^\*\*\* Update File: //p' -e 's/^\*\*\* Delete File: //p' -e 's/^\*\*\* Move to: //p')"
while IFS= read -r p; do
  check_path "$p"
done <<EOF
$patch_paths
EOF

# Shell commands: redirections into, and writing commands on, a protected path. A read such as `cat .gitignore` stays allowed.
cmd="$(alp_field tool_input.command)"
[ -n "$cmd" ] || cmd="$(alp_field tool_input.cmd)"
if [ -n "$cmd" ]; then
  for target in '(\.\/)?([^[:space:]"'"'"';&|<>]*\/)?\.gitignore' '([^[:space:]"'"'"';&|<>]*\/)?private\/tracelog\/alp(\/[^[:space:];&|<>]*)?'; do
    hit=""
    if printf '%s\n' "$cmd" | grep -Eq "(^|[^<0-9&])>>?\|?[[:space:]]*[\"']?$target([\"'[:space:];&|)]|\$)"; then hit=1; fi
    if printf '%s\n' "$cmd" | grep -Eq "(^|[[:space:];&|(])(tee|mv|cp|rm|unlink|truncate|touch|ln|install|dd|rsync|chmod|chown|patch|git[[:space:]]+(mv|rm|checkout|restore))([[:space:]]+[^;&|]*)?[[:space:]][\"']?$target([\"'[:space:];&|)]|\$)"; then hit=1; fi
    if printf '%s\n' "$cmd" | grep -Eq "(^|[[:space:];&|(])(sed|gsed)[[:space:]]+([^;&|]*[[:space:]])?(-[A-Za-z]*i|--in-place)[^;&|]*[[:space:]][\"']?$target"; then hit=1; fi
    if printf '%s\n' "$cmd" | grep -Eq "(^|[[:space:];&|(])(perl|ruby)[[:space:]]+([^;&|]*[[:space:]])?-[A-Za-z]*i[^;&|]*[[:space:]][\"']?$target"; then hit=1; fi
    if [ -n "$hit" ]; then
      case "$target" in
        *gitignore*) check_path ".gitignore" ;;
        *) check_path "private/tracelog/alp/x" ;;
      esac
    fi
  done
fi
exit 0
