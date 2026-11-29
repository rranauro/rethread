#!/usr/bin/env bash
# Checks that sources have their own path (#38): raw/ tells a source from a
# conclusion by name, translate takes only conclusions and learnings, distilling
# writes to SOURCES.md's format, and every note in sources/ holds to it: dated,
# and listed once in sources/INDEX.md.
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
# check is scripts/check-sources, in the plugin, which a session runs after
# distilling (#121). A scan that fails prints a problem line too.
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

# --- one home for each rule, and everything that needs it points there -------
# The routing rule and the terms live in README *What waits in raw*
# (tests/translate.sh checks the terms are there); the note's format in
# SOURCES.md. The rest is checked by pointer, not by sentence.
terms="$(sed -n '/^## What waits in raw/,/^## /p' "$REPO/README.md")"
if [[ "$terms" == *'A file named `raw/note-*.md` is a conclusion'* ]]; then pass "README states the routing rule"
else fail "README states the routing rule" "not under '## What waits in raw' in README.md"; fi
if [[ "$terms" == *'`raw/learning-*.md` is a learning'* ]]; then pass "README routes a learning by its name"
else fail "README routes a learning by its name" "not under '## What waits in raw' in README.md"; fi
for term in '**Distilling**:' '**Distilled source**:'; do
  has GLOSSARY.md "GLOSSARY.md defines ${term%:}" "$term"
done
if [ -f "$REPO/SOURCES.md" ]; then pass "SOURCES.md exists"; else fail "SOURCES.md exists" "missing"; fi
for f in AGENTS.md README.md plugins/rethread/skills/examine/SKILL.md prompts/distill.md; do
  has "$f" "$f points at SOURCES.md" 'SOURCES.md'
done
has SOURCES.md "SOURCES.md has a distilled source say whose claims they are not" "Someone else's claims, not the owner's."

# --- translate takes conclusions and learnings; distill takes sources ---------------------
for p in 'raw/note-*.md' 'raw/learning-*.md'; do
  has prompts/translate.md "translate takes $p" "$p"
  has .claude/skills/distill/SKILL.md "distill turns away $p" "$p"
done
has INTAKE.md "Intake sends you to what tells a source apart" "*What waits in raw*"
SKILL=.claude/skills/distill/SKILL.md
if [ -f "$REPO/$SKILL" ]; then
  pass "$SKILL exists"
  if head -5 "$REPO/$SKILL" | grep -qx 'name: distill'; then pass "the skill is named distill"
  else fail "the skill is named distill" "no 'name: distill' in its frontmatter"; fi
else fail "$SKILL exists" "missing"; fi
has CLAUDE.md "CLAUDE.md grants /distill its writes" '/distill'

# --- the readers of sources/ ------------------------------------------------------
answer="$(grep -F '**Answer questions**' "$REPO/AGENTS.md")"
if [[ "$answer" == *'sources/'* ]]; then pass "answering questions reads sources/"
else fail "answering questions reads sources/" "not in AGENTS.md's Answer questions line"; fi
if [[ "$answer" == *'Finding a saved source'* ]]; then pass "answering questions finds saved sources"
else fail "answering questions finds saved sources" "not in AGENTS.md's Answer questions line"; fi
has README.md "README says how sources are processed" '/distill'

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
# Content is gitignored, so a worktree has none; nor does a rethread folder where nothing
# has been distilled yet.
if [ -d "$REPO/sources" ] && [ -n "$(ls -A "$REPO/sources")" ]; then
  out="$(check_dir "$REPO/sources")"
  if [ -z "$out" ]; then pass "sources/ is well-formed"
  else fail "sources/ is well-formed" "$out"; fi
else printf 'skip %s\n' "real sources/ checks: nothing distilled here yet"; fi

echo
[ "$fails" -eq 0 ] && { echo "all passed"; exit 0; } || { echo "$fails failed"; exit 1; }
