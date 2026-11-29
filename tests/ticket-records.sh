#!/usr/bin/env bash
# Checks that the rethread folder records a ticket in another repo when it's filed, and
# never its status (#31): the rule is stated once in AGENTS.md, and each place a
# role writes about such a ticket points at it.
#
#   tests/ticket-records.sh
set -uo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
fails=0
pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n     %s\n' "$1" "$2"; fails=$((fails+1)); }

# has <file> <description> <fixed string>
has() {
  if grep -qF "$3" "$REPO/$1"; then pass "$2"
  else fail "$2" "not found in $1: $3"; fi
}

rule="Tickets in other repos"
section="$(sed -n "/^## $rule/,/^## /p" "$REPO/AGENTS.md")"

# --- the rule, once, where every role reads it --------------------------------
has AGENTS.md "AGENTS.md has the shared rule" "## $rule"
for part in "the \`save\` skill" "open, blocked, merged or closed"; do
  case "$section" in
    *"$part"*) pass "the rule says: $part" ;;
    *) fail "the rule says: $part" "missing from AGENTS.md, $rule" ;;
  esac
done

# --- each role that writes about a ticket points at it ------------------------
curator="$(sed -n '/^## For the curator/,/^## /p' "$REPO/AGENTS.md")"
case "$curator" in
  *"*$rule*"*) pass "the curator's README rule points at it" ;;
  *) fail "the curator's README rule points at it" "missing from AGENTS.md, For the curator" ;;
esac
has prompts/translate.md "translate points at it" "*$rule*"
has prompts/translate.md "translate drops a status the file states" "even where the file states its status"
examine=plugins/rethread/skills/examine/SKILL.md
has $examine "examine points at it" "*$rule*"
has $examine "examine drops a status a wiki claim states" "even where a wiki entry states its status"
has CLAUDE.md "the maintainer records a ticket it files" "*$rule*"
has plugins/rethread/skills/save/SKILL.md "filing is the owner's yes for the capture that records it" "*$rule*"

echo
[ "$fails" -eq 0 ] && { echo "all passed"; exit 0; } || { echo "$fails failed"; exit 1; }
