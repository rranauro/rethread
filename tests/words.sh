#!/usr/bin/env bash
# Checks the words an owner reads (#6): the plugin's shipped rules, its skills,
# its hooks (their refusals) and the hooks' README, and its scripts
# say "the rethread folder", never "the brain", "brain folder" or "second brain".
# "Second brain" is positioning only: it may stand in a skill's description,
# where it names a phrase the skill answers to, and in the plugin's and the
# marketplace's descriptions, which this doesn't read.
# Guards: what an install receives: the words the plugin's rules, skills, hooks and scripts use for the rethread folder.
#
#   tests/words.sh
set -uo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
fails=0
pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n     %s\n' "$1" "$2"; fails=$((fails+1)); }

# unsaid <file>...: prints file:line for each line an owner reads that says one of
# the old words, or names the old plugin. A skill's description may say "second
# brain", the phrase it answers to, and the glossary's line saying which words to
# avoid names them all.
PLUGIN='`second-brain` plugin|second-brain plugin|install(s|ing|ed)? `second-brain`'
OLD="the brain|brain folder|second brain|$PLUGIN"
IN_DESCRIPTION="the brain|brain folder|$PLUGIN"
unsaid() {
  grep -n -i -E "$OLD" "$@" /dev/null 2>/dev/null |
    grep -v -E '^[^:]*GLOSSARY\.md:[0-9]+:_Avoid_: ' |
    while IFS= read -r hit; do
      case "$hit" in
        *SKILL.md:*:description:*) grep -q -i -E "$IN_DESCRIPTION" <<<"$hit" && printf '%s\n' "$hit" ;;
        *) printf '%s\n' "$hit" ;;
      esac
    done
}

# The check catches the old words, in any case, and spares a skill's description.
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
printf -- '---\ndescription: Use when the owner names their second brain.\n---\nKeep it in the Brain folder.\n' > "$T/SKILL.md"
mkdir -p "$T/b"; printf -- '---\ndescription: Save to the brain, their second brain.\n---\n' > "$T/b/SKILL.md"
printf 'Save it to the brain.\nYour Second Brain.\nThe rethread folder.\n_Avoid_: the brain\nInstalling `second-brain` does it.\n' > "$T/README.md"
found="$(unsaid "$T/SKILL.md" "$T/b/SKILL.md" "$T/README.md" | sed "s#^$T/##" | cut -d: -f1,2 | xargs)"
if [ "$found" = "SKILL.md:4 b/SKILL.md:2 README.md:1 README.md:2 README.md:4 README.md:5" ]; then pass "the check finds the old words and the old plugin, and spares only \"second brain\" in a description"
else fail "the check finds the old words and the old plugin, and spares only \"second brain\" in a description" "found: $found"; fi

P="$REPO/plugins/rethread"
files=()
while IFS= read -r f; do files+=("$f"); done < <({ find "$P/rules" "$P/skills" "$P/hooks" -type f \( -name '*.md' -o -name '*.py' \); find "$P/scripts" -type f ! -name VERSION; } | sort)
[ "${#files[@]}" -gt 20 ] && pass "it reads the rules, skills, hooks and scripts (${#files[@]} files)" || fail "it reads the rules, skills, hooks and scripts" "only ${#files[@]} files"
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

# Each skill still answers to "second brain" (#6), so an owner who says it gets the same skill.
for s in "$P"/skills/*/SKILL.md; do
  d="$(grep -m1 '^description: ' "$s")"
  name="${s%/SKILL.md}"; name="${name##*/}"
  case "$d" in *"second brain"*) pass "the $name skill still answers to \"second brain\"" ;;
    *) fail "the $name skill still answers to \"second brain\"" "$d" ;; esac
done

echo
[ "$fails" -eq 0 ] && { echo "all passed"; exit 0; } || { echo "$fails failed"; exit 1; }
