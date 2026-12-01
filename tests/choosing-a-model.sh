#!/usr/bin/env bash
# Checks the advice on which model to start a conversation on (#33): one text,
# kept here once, word for word in the three places an owner meets it. The setup
# skill says it once setting up is done, before the walkthrough; the plugin's own
# README keeps it beside *Setting it up*, for an owner with only the zip; and the
# repository's README, a shared rule every session reads first, keeps it so a
# session asked which model to start on answers from it. Only formatting may
# differ, so each line is checked without its leading marker. tests/save-skill.sh
# checks that no skill names a model of its own.
#
#   tests/choosing-a-model.sh
set -uo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
fails=0
pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n     %s\n' "$1" "$2"; fails=$((fails+1)); }

# The text, as the issue gives it (#33), one line per line of it.
TEXT=(
  "Choosing a model"
  "rethread uses whichever model you pick when you start a conversation; it can't switch for you."
  "**A quick, clear question:** is this email worth saving, save this link, what have I kept on this? Sonnet: fast, and lighter on your limit."
  "**An open discussion that may wander:** thinking a problem through, weighing a source against what you already think, working out where a project stands. Opus: it follows a meandering thread better, and keeping what you concluded comes at the end."
)

carries() { # carries <label> <file>: the file holds every line of the text
  local missing="" line
  for line in "${TEXT[@]}"; do
    grep -qF -- "$line" "$REPO/$2" 2>/dev/null || missing+="$line"$'\n'
  done
  if [ -z "$missing" ]; then pass "$1"; else fail "$1" "not in $2: $missing"; fi
}

carries "the setup skill tells the owner which model to start on" plugins/rethread/skills/setup/SKILL.md
carries "the plugin's own README keeps it, for an owner with only the zip" plugins/rethread/README.md
carries "the repository's README keeps it, so every session can answer from it" README.md
carries "the plugin's copy of the shared rules carries it" plugins/rethread/rules/README.md

# --- where the setup skill says it --------------------------------------------------
SKILL="$REPO/plugins/rethread/skills/setup/SKILL.md"
advice="$(grep -nF -- "${TEXT[1]}" "$SKILL" | head -1 | cut -d: -f1)"
guard="$(grep -nF -- "Last, the guard check" "$SKILL" | head -1 | cut -d: -f1)"
if [ -n "$advice" ] && [ -n "$guard" ] && [ "$advice" -gt "$guard" ]; then
  pass "it comes once the guard check is refused, at the end of setting up"
else fail "it comes once the guard check is refused, at the end of setting up" "advice at line ${advice:-none}, guard check at ${guard:-none}"; fi
if grep -qF -- "before the walkthrough" "$SKILL"; then pass "it comes before the walkthrough, so an owner who leaves that still sees it"
else fail "it comes before the walkthrough, so an owner who leaves that still sees it" "no 'before the walkthrough' in the setup skill"; fi
if grep -qF -- "It asks nothing and writes nothing" "$SKILL"; then pass "it is said, asking nothing and writing nothing to the rethread folder"
else fail "it is said, asking nothing and writing nothing to the rethread folder" "no 'It asks nothing and writes nothing' in the setup skill"; fi

# --- the READMEs give it a section of its own ---------------------------------------
for f in README.md plugins/rethread/README.md; do
  if grep -qxF -- "## Choosing a model" "$REPO/$f"; then pass "$f has a section of its own for it"
  else fail "$f has a section of its own for it" "no '## Choosing a model' heading"; fi
done

echo
[ "$fails" -eq 0 ] && { echo "all passed"; exit 0; } || { echo "$fails failed"; exit 1; }
