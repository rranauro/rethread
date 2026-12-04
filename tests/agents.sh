#!/usr/bin/env bash
# Checks the maintainer's research subagent never downloads, installs or runs a
# package to look up docs (#42): .claude/agents/research.md names no package
# runner or installer (npx, bunx, ctx7, npm, pip install, uvx, pipx, brew), keeps
# its read-only rule, its lookup ceiling and its Answer, Evidence (with links) and
# Caveats output, and may still use
# WebSearch and WebFetch, which is how it finds official docs instead. Pass a
# file to check that one instead.
#
#   tests/agents.sh [file]
set -uo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
FILE="${1:-$REPO/.claude/agents/research.md}"
fails=0
pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n     %s\n' "$1" "$2"; fails=$((fails+1)); }

if [ ! -f "$FILE" ]; then
  fail "the research agent exists" "no file at $FILE"
  exit 1
fi

# --- it runs no package ------------------------------------------------------------
# Whole words, so "run package managers" in its read-only rule doesn't count.
for word in npx bunx ctx7 npm uvx pipx brew; do
  hit="$(grep -niw -- "$word" "$FILE")"
  if [ -z "$hit" ]; then pass "research names no $word"; else fail "research names no $word" "$hit"; fi
done
hit="$(grep -niE -- 'pip3?[[:space:]]+install' "$FILE")"
if [ -z "$hit" ]; then pass "research names no pip install"; else fail "research names no pip install" "$hit"; fi

# --- it keeps its rules and output ---------------------------------------------------
has() { # has <label> <fixed string>
  if grep -qF -- "$2" "$FILE"; then pass "$1"; else fail "$1" "not in $FILE: $2"; fi
}
has "research keeps its read-only rule" "Never install"
has "research answers under ### Answer" "### Answer"
has "research gives ### Evidence" "### Evidence"
has "research gives ### Caveats" "### Caveats"
has "research keeps its lookup budget" "Ceiling:"
has "research asks for links in Evidence" "source names and links"

tools="$(grep -m1 '^tools:' "$FILE")"
for t in WebSearch WebFetch; do
  if grep -qw -- "$t" <<<"$tools"; then pass "research may use $t"; else fail "research may use $t" "tools line: ${tools:-none}"; fi
done

echo
[ "$fails" -eq 0 ] && { echo "all passed"; exit 0; } || { echo "$fails failed"; exit 1; }
