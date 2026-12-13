#!/usr/bin/env bash
# Checks that the rethread folder records a ticket in another repo when it's filed, and
# never its status (#31): the rule is stated once in AGENTS.md, and each place a
# role writes about such a ticket points at it.
# Guards: what an install receives: the shared rules on recording a ticket in another repo.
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
section="$(sed -n "/^## $rule/,/^## /p" "$REPO/plugins/rethread/rules/AGENTS.md")"

# --- the rule, once, where every role reads it --------------------------------
has plugins/rethread/rules/AGENTS.md "AGENTS.md has the shared rule" "## $rule"
for part in "in the README of the project it bears on, right then" "Their asking for the ticket is their yes to that line" \
            "it goes on close's list as a README change" "open, blocked, merged or closed"; do
  case "$section" in
    *"$part"*) pass "the rule says: $part" ;;
    *) fail "the rule says: $part" "missing from AGENTS.md, $rule" ;;
  esac
done

# --- each role that writes about a ticket points at it ------------------------
curator="$(sed -n '/^## For the curator/,/^## /p' "$REPO/plugins/rethread/rules/AGENTS.md")"
case "$curator" in
  *"*$rule*"*) pass "the curator's README rule points at it" ;;
  *) fail "the curator's README rule points at it" "missing from AGENTS.md, For the curator" ;;
esac
has plugins/rethread/rules/WIKI.md "writing an entry points at it" "*$rule*"
has plugins/rethread/rules/WIKI.md "writing an entry never writes a ticket's status" "never its status"
has plugins/rethread/skills/converse/SKILL.md "converse drops a status a wiki claim states" "even where a wiki entry states its status"
has plugins/rethread/skills/converse/SKILL.md "converse sends a ticket's record to the rule" "*$rule*"
has plugins/rethread/skills/close/SKILL.md "close lists a ticket's record for another project" "the record of a ticket filed for it"

echo
[ "$fails" -eq 0 ] && { echo "all passed"; exit 0; } || { echo "$fails failed"; exit 1; }
