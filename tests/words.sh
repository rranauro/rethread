#!/usr/bin/env bash
# Checks the words an owner reads (#6, #76): every plugin's shipped rules, skills,
# hooks (their refusals) and scripts, each plugin's README, and the plugin's and
# the marketplace's descriptions say "the rethread folder", never "the brain",
# "brain folder" or "second brain". "Second brain" is a framing rethread doesn't
# take on (#76), so it is said nowhere an owner reads, except where the glossary
# lists it to avoid.
# Guards: what an install receives: the words every plugin's rules, skills, hooks, scripts, READMEs and descriptions use for the rethread folder.
#
#   tests/words.sh
set -uo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
fails=0
pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n     %s\n' "$1" "$2"; fails=$((fails+1)); }

# unsaid <file>...: prints file:line for each line an owner reads that says one of
# the old words, or names the old plugin. Only the glossary's line saying which
# words to avoid may name them.
PLUGIN='`second-brain` plugin|second-brain plugin|install(s|ing|ed)? `second-brain`'
OLD="the brain|brain folder|second brain|$PLUGIN"
unsaid() {
  grep -n -i -E "$OLD" "$@" /dev/null 2>/dev/null |
    grep -v -E '^[^:]*GLOSSARY\.md:[0-9]+:_Avoid_: '
}

# The check catches the old words, in any case, a skill's description included,
# and spares only the glossary's _Avoid_ line.
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
printf -- '---\ndescription: Use when the owner names their second brain.\n---\nKeep it in the Brain folder.\n' > "$T/SKILL.md"
mkdir -p "$T/b"; printf -- '---\ndescription: Save to the brain, their second brain.\n---\n' > "$T/b/SKILL.md"
printf 'Save it to the brain.\nYour Second Brain.\nThe rethread folder.\n_Avoid_: the brain\nInstalling `second-brain` does it.\n' > "$T/README.md"
printf '_Avoid_: the brain, second brain\n' > "$T/GLOSSARY.md"
found="$(unsaid "$T/SKILL.md" "$T/b/SKILL.md" "$T/README.md" "$T/GLOSSARY.md" | sed "s#^$T/##" | cut -d: -f1,2 | xargs)"
if [ "$found" = "SKILL.md:2 SKILL.md:4 b/SKILL.md:2 README.md:1 README.md:2 README.md:4 README.md:5" ]; then pass "the check finds the old words and the old plugin, in a description too, and spares only the glossary's _Avoid_ line"
else fail "the check finds the old words and the old plugin, in a description too, and spares only the glossary's _Avoid_ line" "found: $found"; fi

P="$REPO/plugins/rethread"
files=()
while IFS= read -r f; do files+=("$f"); done < <({
  for d in "$REPO"/plugins/*/; do
    for sub in rules skills hooks; do [ -d "$d$sub" ] && find "$d$sub" -type f \( -name '*.md' -o -name '*.py' -o -name '*.json' -o -name '*.sh' \); done
    [ -d "${d}scripts" ] && find "${d}scripts" -type f ! -name VERSION
    [ -f "${d}README.md" ] && printf '%s\n' "${d}README.md"
    [ -f "${d}.claude-plugin/plugin.json" ] && printf '%s\n' "${d}.claude-plugin/plugin.json"
  done
  printf '%s\n' "$REPO/.claude-plugin/marketplace.json" "$REPO/README.md"
} | sed 's#//*#/#g' | sort -u)
[ "${#files[@]}" -gt 20 ] && pass "it reads every plugin's rules, skills, hooks, scripts, README and plugin.json, the marketplace's and the repository's front page (${#files[@]} files)" || fail "it reads every plugin's rules, skills, hooks, scripts, README and plugin.json, the marketplace's and the repository's front page" "only ${#files[@]} files"
left="$(unsaid "${files[@]}" | sed "s#^$REPO/##")"
if [ -z "$left" ]; then pass "what an owner reads says the rethread folder, never the brain, brain folder or second brain"
else fail "what an owner reads says the rethread folder, never the brain, brain folder or second brain" "$(printf '%s\n' "$left" | cut -c1-160 | head -20)"; fi

# "Helpers" is said of nothing (#16): a session stretched it from the scripts to a
# rule it couldn't find. The scripts are "the scripts". The hooks' code may name a
# function helper, so only what is read as prose is checked.
md=(); for f in "${files[@]}"; do [[ $f == *.md ]] && md+=("$f"); done
left="$(grep -n -i -w -E 'helpers?' "${md[@]}" | sed "s#^$REPO/##")"
if [ -z "$left" ]; then pass "what an owner reads says the scripts, never \"helper\" or \"helpers\""
else fail "what an owner reads says the scripts, never \"helper\" or \"helpers\"" "$left"; fi

# No description says "second brain" (#76): not a skill's, a plugin's or the
# marketplace's. The check above covers them; this one names a failure plainly.
descs="$(
  for f in "$REPO"/plugins/*/skills/*/SKILL.md; do grep -H -m1 '^description: ' "$f"; done
  for f in "$REPO"/plugins/*/.claude-plugin/plugin.json "$REPO/.claude-plugin/marketplace.json"; do
    grep -H '"description"' "$f"
  done
)"
left="$(grep -i 'second brain' <<<"$descs" | sed "s#^$REPO/##" | cut -c1-160)"
if [ -z "$left" ]; then pass "no skill, plugin or marketplace description says \"second brain\""
else fail "no skill, plugin or marketplace description says \"second brain\"" "$left"; fi

# Outside the rethread folder's sessions, converse still saves when the owner says
# "rethread", "the rethread folder" or one of its projects (#76).
d="$(grep -m1 '^description: ' "$P/skills/converse/SKILL.md")"
for want in '"rethread"' 'the rethread folder' 'one of its projects'; do
  case "$d" in *"$want"*) pass "the converse skill still answers to $want" ;;
    *) fail "the converse skill still answers to $want" "$d" ;; esac
done

echo
[ "$fails" -eq 0 ] && { echo "all passed"; exit 0; } || { echo "$fails failed"; exit 1; }
