#!/bin/bash
# install.sh installs alp-and-agents at user scope for Claude Code and Codex, never into a project. It is idempotent: running it again replaces the kit's own entries and leaves everything else as it was. It prints every change it makes.
#
# Claude Code: registers this checkout as a plugin marketplace and installs the plugin from it, so hooks, skills and commands load in every session.
# Codex:       merges the kit's hooks into ~/.codex/hooks.json without touching other entries, copies the execpolicy rules to ~/.codex/rules/, and links the generated skills into ~/.codex/skills/.

set -u
KIT="$(cd "$(dirname "$0")" && pwd)"
CODEX_HOME="${CODEX_HOME:-$HOME/.codex}"
MARK="ALP_AND_AGENTS=1"
stamp="$(date +%Y%m%d-%H%M%S)"

say() { printf '%s\n' "$*"; }
have() { command -v "$1" >/dev/null 2>&1; }

say "alp-and-agents: installing from $KIT"
for t in git jq python3 verilator claude codex; do
  if have "$t"; then say "  found   $t ($(command -v "$t"))"; else say "  missing $t"; fi
done
if ! have jq && ! have python3; then
  say "The hooks need jq or python3 to read their input. Install jq (brew install jq) and run install.sh again."
  exit 1
fi
chmod +x "$KIT"/hooks/*.sh "$KIT"/sync.sh "$KIT"/tests/*.sh "$KIT"/scripts/*.sh 2>/dev/null

"$KIT/sync.sh" >/dev/null || { say "sync.sh failed; fix dist/ before installing"; exit 1; }
say "regenerated dist/"

# ---- Claude Code ---------------------------------------------------------
if have claude; then
  if claude plugin marketplace list 2>/dev/null | grep -q 'alp-and-agents'; then
    claude plugin marketplace update alp-and-agents >/dev/null 2>&1 && say "Claude Code: refreshed marketplace alp-and-agents"
  else
    claude plugin marketplace add "$KIT" && say "Claude Code: added marketplace alp-and-agents ($KIT)"
  fi
  if claude plugin list 2>/dev/null | grep -q 'alp-and-agents@alp-and-agents'; then
    say "Claude Code: plugin alp-and-agents already installed; it reads this checkout directly, so edits apply at the next session or /reload-plugins"
  else
    claude plugin install alp-and-agents@alp-and-agents && say "Claude Code: installed plugin alp-and-agents@alp-and-agents at user scope"
  fi
else
  say "Claude Code: claude not found. Later, run: claude plugin marketplace add \"$KIT\" && claude plugin install alp-and-agents@alp-and-agents"
fi

# ---- Codex ---------------------------------------------------------------
mkdir -p "$CODEX_HOME/rules" "$CODEX_HOME/skills"

hooks="$CODEX_HOME/hooks.json"
new="$(mktemp -t alp-hooks.XXXXXX)"
sed "s|__ALP_AND_AGENTS_HOME__|$KIT|g" "$KIT/codex/hooks.json" > "$new"
[ -f "$hooks" ] && cp "$hooks" "$hooks.bak-$stamp" && say "Codex: backed up $hooks to $hooks.bak-$stamp"
merged="$(mktemp -t alp-merged.XXXXXX)"
if have jq; then
  existing='{}'
  [ -f "$hooks" ] && existing="$(cat "$hooks")"
  printf '%s' "$existing" | jq --slurpfile kit "$new" --arg mark "$MARK" '
    .hooks = (.hooks // {})
    | .hooks |= with_entries(.value |= (map(.hooks |= map(select((.command // "") | contains($mark) | not))) | map(select((.hooks | length) > 0))))
    | reduce ($kit[0].hooks | to_entries[]) as $e (.; .hooks[$e.key] = ((.hooks[$e.key] // []) + $e.value))
    | .hooks |= with_entries(select((.value | length) > 0))
  ' > "$merged"
else
  python3 - "$hooks" "$new" "$MARK" > "$merged" <<'PY'
import json, os, sys
path, kitp, mark = sys.argv[1:4]
cur = json.load(open(path)) if os.path.exists(path) else {}
kit = json.load(open(kitp))
hooks = cur.setdefault("hooks", {})
for ev in list(hooks):
    groups = []
    for g in hooks[ev]:
        g["hooks"] = [h for h in g.get("hooks", []) if mark not in h.get("command", "")]
        if g["hooks"]:
            groups.append(g)
    hooks[ev] = groups
for ev, groups in kit["hooks"].items():
    hooks.setdefault(ev, []).extend(groups)
cur["hooks"] = {k: v for k, v in hooks.items() if v}
print(json.dumps(cur, indent=2))
PY
fi
mv "$merged" "$hooks"
rm -f "$new"
say "Codex: merged the kit's SessionStart, UserPromptSubmit, PreToolUse, PostToolUse and Stop hooks into $hooks"

{
  printf '# Installed by alp-and-agents install.sh from %s. Edit codex/rules/alp-and-agents.rules there and run install.sh again.\n' "$KIT"
  cat "$KIT/codex/rules/alp-and-agents.rules"
} > "$CODEX_HOME/rules/alp-and-agents.rules"
say "Codex: wrote $CODEX_HOME/rules/alp-and-agents.rules"
if have codex; then
  if codex execpolicy check --rules "$CODEX_HOME/rules/alp-and-agents.rules" git commit -m check 2>/dev/null | grep -q '"decision":"forbidden"'; then
    say "Codex: execpolicy check confirms git commit is forbidden"
  else
    say "Codex: execpolicy check did not report git commit as forbidden; run tests/test-execpolicy.sh"
  fi
fi

for d in "$KIT"/dist/skills/*/; do
  name="$(basename "$d")"
  link="$CODEX_HOME/skills/alp-and-agents-$name"
  if [ -L "$link" ] || [ ! -e "$link" ]; then
    rm -f "$link"
    ln -s "${d%/}" "$link"
    say "Codex: linked skill $link"
  else
    say "Codex: $link exists and is not a link; left alone"
  fi
done

cat <<EOF

Done. Next steps:
  1. Codex loads new hooks only after you trust them: start codex and run /hooks, then trust the alp-and-agents entries.
  2. Claude Code: start a new session, or run /reload-plugins in an open one. /hooks lists the plugin's hooks.
  3. In each governed repository, run /onboard once per clone. .git/info/exclude is per clone, so a fresh clone shows the generated files as untracked until then.
  4. Run tests/run.sh to check the hooks on this machine.
EOF
