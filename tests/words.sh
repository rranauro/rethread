#!/usr/bin/env bash
# Checks the words an owner reads (#6): the plugin's shipped rules, its skills,
# its hooks (their refusals) and the hooks' README, and the repository's README
# say "the rethread folder", never "the brain", "brain folder" or "second brain".
# "Second brain" is positioning only: it may stand in a skill's description,
# where it names a phrase the skill answers to, and in the plugin's and the
# marketplace's descriptions, which this doesn't read.
#
#   tests/words.sh
set -uo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
fails=0
pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n     %s\n' "$1" "$2"; fails=$((fails+1)); }

# unsaid <file>...: prints file:line for each line an owner reads that says one of
# the old words. A skill's description line is left out, and a glossary line
# saying which words to avoid.
unsaid() {
  grep -n -i -E 'the brain|brain folder|second brain' "$@" /dev/null 2>/dev/null |
    grep -v -E '^[^:]*SKILL\.md:[0-9]+:description: |^[^:]*:[0-9]+:_Avoid_: '
}

# The check catches the old words, in any case, and spares a skill's description.
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
printf -- '---\ndescription: Use when the owner names their second brain.\n---\nKeep it in the Brain folder.\n' > "$T/SKILL.md"
printf 'Save it to the brain.\nYour Second Brain.\nThe rethread folder.\n' > "$T/README.md"
found="$(unsaid "$T/SKILL.md" "$T/README.md" | sed "s#^$T/##" | cut -d: -f1,2 | xargs)"
if [ "$found" = "SKILL.md:4 README.md:1 README.md:2" ]; then pass "the check finds the old words and spares a skill's description"
else fail "the check finds the old words and spares a skill's description" "found: $found"; fi

P="$REPO/plugins/rethread"
files=("$REPO/README.md" "$P/hooks/README.md")
while IFS= read -r f; do files+=("$f"); done < <(find "$P/rules" "$P/skills" "$P/hooks" -type f \( -name '*.md' -o -name '*.py' \) | sort)
[ "${#files[@]}" -gt 20 ] && pass "it reads the rules, skills, hooks and README (${#files[@]} files)" || fail "it reads the rules, skills, hooks and README" "only ${#files[@]} files"
left="$(unsaid "${files[@]}" | sed "s#^$REPO/##")"
if [ -z "$left" ]; then pass "what an owner reads says the rethread folder, never the brain, brain folder or second brain"
else fail "what an owner reads says the rethread folder, never the brain, brain folder or second brain" "$(printf '%s\n' "$left" | cut -c1-160 | head -20)"; fi

# Each skill still answers to "second brain" (#6), so an owner who says it gets the same skill.
for s in "$P"/skills/*/SKILL.md; do
  d="$(grep -m1 '^description: ' "$s")"
  name="${s%/SKILL.md}"; name="${name##*/}"
  case "$d" in *"second brain"*) pass "the $name skill still answers to \"second brain\"" ;;
    *) fail "the $name skill still answers to \"second brain\"" "$d" ;; esac
done

echo
[ "$fails" -eq 0 ] && { echo "all passed"; exit 0; } || { echo "$fails failed"; exit 1; }
