#!/bin/bash
# guard-paths.sh: no tool and no shell command writes, moves or deletes a .gitignore or anything under private/tracelog/alp/ in a governed repo; reads stay allowed.

. "$(dirname "$0")/lib.sh"
R="$(new_repo epoch)"
OTHER="$(new_repo outsider none)"
mkdir -p "$R/sub" "$R/private/tracelog/alp" "$R/private/tracelog/claude"

file_tool() {
  # file_tool EXPECT TOOL PATH
  run_hook guard-paths.sh claude "$(payload PreToolUse "$4" tool_name "$2" tool_input.file_path "$3")"
  if [ "$1" = deny ]; then expect_denied "deny  $2 $3"; else expect_allowed "allow $2 $3"; fi
}
shell() {
  run_hook guard-paths.sh claude "$(payload PreToolUse "$3" tool_name Bash tool_input.command "$2")"
  if [ "$1" = deny ]; then expect_denied "deny  $2"; else expect_allowed "allow $2"; fi
}
patch_tool() {
  run_hook guard-paths.sh codex "$(payload PreToolUse "$R" tool_name apply_patch tool_input.input "$2")"
  if [ "$1" = deny ]; then expect_denied "deny  apply_patch $3"; else expect_allowed "allow apply_patch $3"; fi
}

echo "file tools"
file_tool deny Write "$R/.gitignore" "$R"
file_tool deny Edit "$R/sub/.gitignore" "$R"
file_tool deny Edit .gitignore "$R"
file_tool deny Write "$R/private/tracelog/alp/2026-11-30T10-00-00_note.md" "$R"
file_tool deny Write private/tracelog/alp/x.md "$R"
file_tool allow Write "$R/README.md" "$R"
file_tool allow Write "$R/private/tracelog/claude/2026-11-30T10-00-00_ok.md" "$R"
file_tool allow Write "$R/docs/gitignore-notes.md" "$R"
file_tool allow Write "$OTHER/.gitignore" "$OTHER"

echo "shell commands"
shell deny 'echo "*.log" >> .gitignore' "$R"
shell deny 'printf x > sub/.gitignore' "$R"
shell deny "sed -i '' 's/build/dist/' .gitignore" "$R"
shell deny 'sed -i.bak -e s/a/b/ .gitignore' "$R"
shell deny "perl -pi -e 's/a/b/' .gitignore" "$R"
shell deny 'rm .gitignore' "$R"
shell deny 'mv .gitignore old' "$R"
shell deny 'cp /tmp/x .gitignore' "$R"
shell deny 'echo x | tee -a .gitignore' "$R"
shell deny 'git rm --cached .gitignore' "$R"
shell deny 'echo note > private/tracelog/alp/x.md' "$R"
shell deny 'mv private/tracelog/alp/a.md "private/tracelog/alp/[READ]a.md"' "$R"
shell deny 'rm -rf private/tracelog/alp' "$R"
shell allow 'cat .gitignore' "$R"
shell allow 'grep build .gitignore' "$R"
shell allow 'git diff -- .gitignore' "$R"
shell allow 'ls private/tracelog/alp' "$R"
shell allow 'cat private/tracelog/alp/x.md' "$R"
shell allow 'echo x > notes.txt' "$R"
shell allow 'echo x >> .gitignore' "$OTHER"

echo "apply_patch"
patch_tool deny "$(printf '*** Begin Patch\n*** Update File: .gitignore\n@@\n-build/\n+dist/\n*** End Patch\n')" ".gitignore"
patch_tool deny "$(printf '*** Begin Patch\n*** Add File: private/tracelog/alp/n.md\n+x\n*** End Patch\n')" "private/tracelog/alp/n.md"
patch_tool deny "$(printf '*** Begin Patch\n*** Update File: notes.md\n*** Move to: .gitignore\n*** End Patch\n')" "move to .gitignore"
patch_tool allow "$(printf '*** Begin Patch\n*** Update File: README.md\n@@\n-hello\n+hi\n*** End Patch\n')" "README.md"

finish
