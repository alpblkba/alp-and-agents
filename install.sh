#!/bin/bash
# install.sh installs alp-and-agents at user scope for Claude Code and Codex, never into a project. It is idempotent: running it again replaces the kit's own entries and leaves everything else as it was. It prints every change it makes.
#
# Claude Code: registers this checkout as a plugin marketplace and installs the plugin from it, so hooks, skills and commands load in every session.
# Codex:       merges the kit's hooks into ~/.codex/hooks.json without touching other entries, copies the execpolicy rules to ~/.codex/rules/, and links the generated skills into ~/.codex/skills/.

set -u
WITH_PLUGINS=0
WITH_ADR=0
for a in "$@"; do
  case "$a" in
    --with-plugins) WITH_PLUGINS=1 ;;
    --with-adr) WITH_ADR=1 ;;
    -h|--help) printf 'usage: install.sh [--with-plugins] [--with-adr]\n  --with-plugins  also install the approved plugins and skills from standard/plugins.md\n  --with-adr      also install Uber ADR Sensor and Discovery as local command-line tools\n'; exit 0 ;;
    *) printf 'install.sh: unknown option %s\n' "$a"; exit 1 ;;
  esac
done
KIT="$(cd "$(dirname "$0")" && pwd)"
CODEX_HOME="${CODEX_HOME:-$HOME/.codex}"
MARK="ALP_AND_AGENTS=1"
stamp="$(date +%Y%m%d-%H%M%S)"

say() { printf '%s\n' "$*"; }
FAILED=0
FAILURES=""
fail() { FAILED=$((FAILED + 1)); FAILURES="$FAILURES
  - $*"; printf 'FAILED: %s\n' "$*"; }
valid_json() {
  if have jq; then jq -e . "$1" >/dev/null 2>&1; else python3 -c 'import json,sys; json.load(open(sys.argv[1]))' "$1" 2>/dev/null; fi
}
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
    if claude plugin marketplace add "$KIT" >/dev/null 2>&1; then say "Claude Code: added marketplace alp-and-agents ($KIT)"; else fail "Claude Code: could not add marketplace $KIT"; fi
  fi
  if claude plugin list 2>/dev/null | grep -q 'alp-and-agents@alp-and-agents'; then
    say "Claude Code: plugin alp-and-agents already installed; it reads this checkout directly, so edits apply at the next session or /reload-plugins"
  else
    if claude plugin install alp-and-agents@alp-and-agents >/dev/null 2>&1; then say "Claude Code: installed plugin alp-and-agents@alp-and-agents at user scope"; else fail "Claude Code: could not install alp-and-agents@alp-and-agents"; fi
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
  merge_rc=$?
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
  merge_rc=$?
fi
# The live file is replaced only when the merge succeeded and its output parses, so a malformed existing hooks.json is reported and left exactly as it was.
if [ "${merge_rc:-1}" -eq 0 ] && [ -s "$merged" ] && valid_json "$merged"; then
  mv "$merged" "$hooks"
  say "Codex: merged the kit's SessionStart, UserPromptSubmit, PreToolUse, PostToolUse and Stop hooks into $hooks"
else
  rm -f "$merged"
  fail "Codex: could not merge hooks into $hooks (is it valid JSON?); the file was left unchanged"
fi
rm -f "$new"

{
  printf '# Installed by alp-and-agents install.sh from %s. Edit codex/rules/alp-and-agents.rules there and run install.sh again.\n' "$KIT"
  cat "$KIT/codex/rules/alp-and-agents.rules"
} > "$CODEX_HOME/rules/alp-and-agents.rules"
say "Codex: wrote $CODEX_HOME/rules/alp-and-agents.rules"

# AGENTS.md carries the full standard and writing contract, which is larger than Codex's default limit of 32768 bytes for project instructions. Root keys must come before any table in TOML, so the key is inserted at the top.
cfg="$CODEX_HOME/config.toml"
touch "$cfg"
if grep -qE '^[[:space:]]*project_doc_max_bytes[[:space:]]*=' "$cfg"; then
  say "Codex: project_doc_max_bytes is already set in $cfg ($(grep -E '^[[:space:]]*project_doc_max_bytes' "$cfg" | head -1 | tr -d ' ')); dist/AGENTS.md needs at least $(wc -c < "$KIT/dist/AGENTS.md" | tr -d ' ') bytes"
else
  cp "$cfg" "$cfg.bak-$stamp"
  { printf '# Set by alp-and-agents install.sh: AGENTS.md is larger than the 32768-byte default.\nproject_doc_max_bytes = 65536\n\n'; cat "$cfg.bak-$stamp"; } > "$cfg"
  say "Codex: set project_doc_max_bytes = 65536 at the top of $cfg (backup $cfg.bak-$stamp)"
fi
if have codex; then
  if codex execpolicy check --rules "$CODEX_HOME/rules/alp-and-agents.rules" git commit -m check 2>/dev/null | grep -q '"decision":"forbidden"'; then
    say "Codex: execpolicy check confirms git commit is forbidden"
  else
    fail "Codex: execpolicy check did not report git commit as forbidden; run tests/test-execpolicy.sh"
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

# ---- Approved plugins (standard/plugins.md, pinned in standard/plugins.lock) -
LOCK="$KIT/standard/plugins.lock"
lock_field() { awk -F '\t' -v n="$1" -v f="$2" '!/^#/ && $1 == n { print $f; exit }' "$LOCK"; }
pin_note() {
  # Warns when Alp has not yet marked a pinned commit as reviewed.
  [ "$(lock_field "$1" 5)" = yes ] || say "  note: $1 is pinned to $(lock_field "$1" 4 | cut -c1-12) but not marked reviewed in standard/plugins.lock"
}
claude_marketplace_pinned() {
  # Registers <owner/repo> at the locked commit; `claude plugin marketplace add owner/repo@<sha>` pins a GitHub marketplace to that ref.
  local name="$1" repo sha
  repo="$(lock_field "$name" 3)"; sha="$(lock_field "$name" 4)"
  [ -n "$repo" ] && [ -n "$sha" ] || { fail "standard/plugins.lock has no entry for $name"; return 1; }
  pin_note "$name"
  if claude plugin marketplace list 2>/dev/null | grep -q "$name"; then
    say "Claude Code: marketplace $name is already registered. If it was added without the pin, run: claude plugin marketplace remove $name && claude plugin marketplace add $repo@$sha"
    return 0
  fi
  if claude plugin marketplace add "$repo@$sha" >/dev/null 2>&1; then say "Claude Code: added marketplace $repo pinned at ${sha%"${sha#????????????}"}"
  else fail "Claude Code: could not add marketplace $repo@$sha (check that this Claude Code version accepts owner/repo@<sha>)"; return 1; fi
}
claude_plugin() {
  local ref="$1"
  if claude plugin list 2>/dev/null | grep -q "$ref"; then say "Claude Code: $ref already installed"
  elif claude plugin install "$ref" >/dev/null 2>&1; then say "Claude Code: installed $ref"
  else fail "Claude Code: could not install $ref"; fi
}
codex_plugin() {
  # Codex has no documented way to pin a marketplace to a commit, so these installs follow upstream and are flagged as unpinned.
  local src="$1" ref="$2"
  codex plugin marketplace add "$src" >/dev/null 2>&1
  if codex plugin add "$ref" >/dev/null 2>&1; then say "Codex: installed $ref (unpinned: Codex follows the upstream default branch)"
  else fail "Codex: could not install $ref; run: codex plugin marketplace add $src && codex plugin add $ref"; fi
}
skill_from_repo() {
  # skill_from_repo <lock name> <path of the skill folder> <name>: copies one skill folder at the locked commit into ~/.claude/skills/<name>.
  local repo sha path="$2" name="$3" tmp dest="$HOME/.claude/skills/$3"
  repo="$(lock_field "$1" 3)"; sha="$(lock_field "$1" 4)"
  if [ -e "$dest" ] && [ ! -f "$dest/.alp-and-agents" ]; then say "Claude Code: $dest exists and was not installed by alp-and-agents; left alone"; return 0; fi
  tmp="$(mktemp -d -t alp-skill.XXXXXX)" || { fail "could not create a temporary directory"; return 1; }
  if git -C "$tmp" init -q r 2>/dev/null \
     && git -C "$tmp/r" remote add origin "https://github.com/$repo" \
     && git -C "$tmp/r" sparse-checkout set "$path" 2>/dev/null \
     && git -C "$tmp/r" fetch -q --depth 1 origin "$sha" 2>/dev/null \
     && git -C "$tmp/r" checkout -q FETCH_HEAD 2>/dev/null \
     && [ -f "$tmp/r/$path/SKILL.md" ]; then
    mkdir -p "$HOME/.claude/skills"
    [ -d "$dest" ] && mv "$dest" "$dest.bak-$stamp"
    cp -R "$tmp/r/$path" "$dest"
    printf 'Installed by alp-and-agents install.sh from https://github.com/%s/tree/%s/%s on %s\n' "$repo" "$sha" "$path" "$stamp" > "$dest/.alp-and-agents"
    say "Claude Code: installed skill $name from $repo at ${sha%"${sha#????????????}"}"
  else
    fail "Claude Code: could not fetch $repo/$path at $sha"
  fi
  rm -rf "$tmp"
}

if [ "$WITH_PLUGINS" = 1 ]; then
  if have claude; then
    claude_marketplace_pinned ponytail && claude_plugin ponytail@ponytail
    claude_marketplace_pinned trailofbits && { claude_plugin differential-review@trailofbits; claude_plugin variant-analysis@trailofbits; }
    # skill-creator comes from Anthropic's official marketplace. Its name is reserved, so it cannot be re-added here under a pin; it follows Anthropic's updates and is not listed in plugins.lock.
    claude_plugin skill-creator@claude-plugins-official
    pin_note superpowers
    skill_from_repo superpowers skills/systematic-debugging systematic-debugging
    skill_from_repo superpowers skills/verification-before-completion verification-before-completion
  else
    fail "Claude Code: claude not found; approved plugins not installed"
  fi
  if have codex; then
    codex_plugin DietrichGebert/ponytail ponytail@ponytail
    codex_plugin trailofbits/skills differential-review@trailofbits
    codex_plugin trailofbits/skills variant-analysis@trailofbits
  fi
fi

# ---- Uber ADR local tools, pinned in standard/plugins.lock ---------------
if [ "$WITH_ADR" = 1 ]; then
  adr_sha="$(lock_field uber-adr 4)"
  pin_note uber-adr
  if ! have uv; then
    fail "ADR: uv not found (brew install uv); adr-sensor and adr-discovery not installed"
  elif [ -z "$adr_sha" ]; then
    fail "standard/plugins.lock has no entry for uber-adr"
  else
    for tool in Sensor Discovery; do
      if uv tool install --force "git+https://github.com/uber/ADR@$adr_sha#subdirectory=$tool" >/dev/null 2>&1; then say "ADR: installed adr-$(printf '%s' "$tool" | tr 'A-Z' 'a-z') at ${adr_sha%"${adr_sha#????????????}"}"
      else fail "ADR: could not install $tool from uber/ADR@$adr_sha"; fi
    done
  fi
fi

if [ "$FAILED" -gt 0 ]; then
  printf '\nalp-and-agents: %s step(s) failed:%s\nEverything else above was applied. Fix the failures and run install.sh again; it is idempotent.\n' "$FAILED" "$FAILURES"
  exit 1
fi

cat <<EOF

Done. Next steps:
  1. Codex loads new hooks only after you trust them: start codex and run /hooks, then trust the alp-and-agents entries.
  2. Claude Code: start a new session, or run /reload-plugins in an open one. /hooks lists the plugin's hooks.
  3. In each governed repository, run /onboard once per clone. .git/info/exclude is per clone, so a fresh clone shows the generated files as untracked until then.
  4. Run tests/run.sh to check the hooks on this machine.
  5. Codex plugins added with --with-plugins also need their hooks trusted through /hooks.
EOF
