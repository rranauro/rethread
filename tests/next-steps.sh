#!/usr/bin/env bash
# Checks that a next step the owner settles stays open until they close it (#34): the
# rule is stated once in AGENTS.md, with both item formats and the marked
# suggestion block, and each role that writes a README points at it.
# Intake's closing offer is checked in tests/intake-offer.sh.
#
#   tests/next-steps.sh
set -uo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
fails=0
pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n     %s\n' "$1" "$2"; fails=$((fails+1)); }

# has <file> <description> <fixed string>
has() {
  if grep -qF -- "$3" "$REPO/$1"; then pass "$2"
  else fail "$2" "not found in $1: $3"; fi
}

rule="Next steps"
agents="$(<"$REPO/AGENTS.md")"
section="$(sed -n "/^## $rule/,/^## /p" <<<"$agents")"
curator="$(sed -n '/^## For the curator/,/^## /p' <<<"$agents")"

# says <text> <where> <description> <fixed string>
says() {
  case "$1" in
    *"$4"*) pass "$3" ;;
    *) fail "$3" "not in $2: $4" ;;
  esac
}

# --- the rule, once, where every role reads it --------------------------------
n="$(grep -c "^## $rule" <<<"$agents")"
[ "$n" -eq 1 ] && pass "AGENTS.md states the rule once" \
  || fail "AGENTS.md states the rule once" "found $n \"## $rule\" sections"
for part in "- **Opened YYYY-MM-DD** —" "- **Opened YYYY-MM-DD, done YYYY-MM-DD** —" \
            "## Done or dropped" "not settled by the owner:**" "next_step:" "*Tickets in other repos*"; do
  says "$section" "AGENTS.md, $rule" "the rule has: $part" "$part"
done
says "$curator" "AGENTS.md, For the curator" "the curator's README rule points at it" "*$rule*"

# --- the README every project starts from has both sections -------------------
has templates/project-README.md "the README template has Next" "## Next"
has templates/project-README.md "the README template has Done or dropped" "## Done or dropped"

# --- examining points at it, and leaves the steps to the owner ----------------------
examine=plugins/second-brain/skills/examine/SKILL.md
has $examine "examine points at it" "*$rule*"
has $examine "a step examine suggests is the owner's to take up" "only if the owner commits to it"
has prompts/translate.md "translate points at it" "*$rule*"
has prompts/translate.md "translate files a next_step conclusion" "next_step:"
has plugins/second-brain/skills/save/SKILL.md "capture documents the next_step line" "next_step:"

echo
[ "$fails" -eq 0 ] && { echo "all passed"; exit 0; } || { echo "$fails failed"; exit 1; }
