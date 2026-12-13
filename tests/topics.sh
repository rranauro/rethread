#!/usr/bin/env bash
# Checks that no role depends on a pre-declared list of the owner's topics: the wiki
# shows what they think about, so no instruction file keeps or points at a list.
# Intake still takes any topic with no project of its own.
# Guards: what an install receives: no shipped rule keeping a list of the owner's topics.
#
#   tests/topics.sh
set -uo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
fails=0
pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n     %s\n' "$1" "$2"; fails=$((fails+1)); }

# --- no instruction file keeps or points at a topic list -----------------------
files=("$REPO/plugins/rethread/rules/AGENTS.md" "$REPO/plugins/rethread/rules/README.md" "$REPO"/plugins/rethread/rules/prompts/*.md \
       "$REPO/plugins/rethread/rules/INTAKE.md" "$REPO"/plugins/rethread/rules/templates/*.md)
for phrase in "Topics I think about" "topics line" "topics that matter are listed"; do
  hits="$(grep -lF "$phrase" "${files[@]}" 2>/dev/null | sort -u | sed "s|^$REPO/||")"
  if [ -z "$hits" ]; then pass "no instruction file says \"$phrase\""
  else fail "no instruction file says \"$phrase\"" "$(tr '\n' ' ' <<<"$hits")"; fi
done

# --- Intake still takes any topic with no project of its own -------------------
intake="$REPO/plugins/rethread/rules/INTAKE.md"
if grep -qF "any topic that has no \`projects/\` folder of its own" "$intake"; then
  pass "Intake takes any topic with no project"
else fail "Intake takes any topic with no project" "wording not found in ${intake#"$REPO"/}"; fi

echo
[ "$fails" -eq 0 ] && { echo "all passed"; exit 0; } || { echo "$fails failed"; exit 1; }
