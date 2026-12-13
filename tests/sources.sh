#!/usr/bin/env bash
# Checks that a source is kept as the owner gave it, where it was saved, with no
# separate distilled file made (#54), that a later session can find it, and that
# the older distilled sources in sources/ still hold to the form they were
# written in (#38): dated, and listed once in sources/INDEX.md.
# Guards: what an install receives: SOURCES.md and how a saved source is found.
#
#   tests/sources.sh            check the repo and the real sources/
#   tests/sources.sh <dir>      check another sources directory
set -uo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
FIX="$REPO/tests/fixtures/sources"
fails=0
pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n     %s\n' "$1" "$2"; fails=$((fails+1)); }
has() { # has <file> <label> <fixed string>
  if grep -qF -- "$3" "$REPO/$1"; then pass "$2"; else fail "$2" "not in $1: $3"; fi
}

# Prints one line per problem in a sources directory, against SOURCES.md. The
# check is scripts/check-sources, in the plugin (#121), kept for the older
# distilled sources. A scan that fails prints a problem line too.
check_dir() {
  python3 -I "$REPO/plugins/rethread/scripts/check-sources" "$1"
  local status=$?
  [ "$status" -le 1 ] || echo "scan of $1 failed (exit $status)"
}

if [ $# -ge 1 ]; then
  out="$(check_dir "$1")"
  [ -z "$out" ] && { echo "all passed"; exit 0; }
  printf '%s\n' "$out"; exit 1
fi

# --- a source stays where it was saved, and no distilled file is made -----------
terms="$(sed -n '/^## What raw holds/,/^## /p' "$REPO/plugins/rethread/rules/README.md")"
if [[ "$terms" == *'A source stays where it was saved.'* ]]; then pass "README keeps a source where it was saved"
else fail "README keeps a source where it was saved" "not under '## What raw holds' in README.md"; fi
if [[ "$terms" == *'`captured:`'* ]]; then pass "README keeps a source with the day it was saved"
else fail "README keeps a source with the day it was saved" "no captured: under '## What raw holds' in README.md"; fi
has plugins/rethread/rules/SOURCES.md "SOURCES.md says no distilled file is made" "No separate distilled file is made."
has plugins/rethread/rules/SOURCES.md "SOURCES.md says nothing writes a distilled source now" "Nothing writes one now"
has plugins/rethread/rules/SOURCES.md "SOURCES.md defines a distilled source" '`sources/` holds distilled sources, made before 2026-12-12: each is one source cut down around the owner'"'"'s reason for saving it, never an entry'
if [ -f "$REPO/plugins/rethread/rules/SOURCES.md" ]; then pass "SOURCES.md exists"; else fail "SOURCES.md exists" "missing"; fi
for f in plugins/rethread/rules/AGENTS.md plugins/rethread/rules/README.md plugins/rethread/skills/converse/SKILL.md; do
  has "$f" "$f points at SOURCES.md" 'SOURCES.md'
done
for f in plugins/rethread/rules/prompts/distill.md; do
  if [ -e "$REPO/$f" ]; then fail "$f is gone" "still there"; else pass "$f is gone"; fi
done

# --- the readers of sources/ ------------------------------------------------------
answer="$(grep -F '**Answer questions**' "$REPO/plugins/rethread/rules/AGENTS.md")"
if [[ "$answer" == *'/sources'* ]]; then pass "answering questions reads the older sources/"
else fail "answering questions reads the older sources/" "not in AGENTS.md's Answer questions line"; fi
if [[ "$answer" == *'Finding a saved source'* ]]; then pass "answering questions finds saved sources"
else fail "answering questions finds saved sources" "not in AGENTS.md's Answer questions line"; fi

# --- the format check itself ------------------------------------------------------
out="$(check_dir "$FIX/good")"
if [ -z "$out" ]; then pass "good sample passes the format check"
else fail "good sample passes the format check" "$out"; fi
for d in "$FIX"/bad/*/; do
  [ -d "$d" ] || { fail "bad samples exist" "nothing in $FIX/bad"; break; }
  name="$(basename "$d")"
  if [ -n "$(check_dir "$d")" ]; then pass "bad sample $name is caught"
  else fail "bad sample $name is caught" "format check found nothing"; fi
done

# --- the real sources/ ------------------------------------------------------------
# Content is gitignored, so a worktree has none; nor does a rethread folder set up
# after 2026-12-12.
if [ -d "$REPO/sources" ] && [ -n "$(ls -A "$REPO/sources")" ]; then
  out="$(check_dir "$REPO/sources")"
  if [ -z "$out" ]; then pass "sources/ is well-formed"
  else fail "sources/ is well-formed" "$out"; fi
else printf 'skip %s\n' "real sources/ checks: no older distilled sources here"; fi

echo
[ "$fails" -eq 0 ] && { echo "all passed"; exit 0; } || { echo "$fails failed"; exit 1; }
