#!/usr/bin/env bash
# Checks that instruction files call Intake by the name it has in the Cowork app
# (#21). It is the one project git tracks, so it is the only one what ships
# names; another project's old name is content, and stays out of here (#84). A
# line that carries a date (YYYY-MM-DD) is history and keeps the old name.
# Guards: what an install receives: shipped text calling Intake by its app name.
#
#   tests/project-names.sh
set -uo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
fails=0
pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n     %s\n' "$1" "$2"; fails=$((fails+1)); }

# Names Intake had before it took its app name.
retired=("Brain intake")

# Every Markdown file that ships: the shared rules, the recipe, the skills.
# Content is gitignored, so it is never searched.
for name in "${retired[@]}"; do
  hits="$(git -C "$REPO" grep -nF "$name" -- 'plugins/*.md' | grep -vE '[0-9]{4}-[0-9]{2}-[0-9]{2}')"
  if [ -z "$hits" ]; then pass "no instruction file calls a project \"$name\""
  else fail "no instruction file calls a project \"$name\"" "$(cut -d: -f1,2 <<<"$hits" | tr '\n' ' ')"; fi
done

echo
[ "$fails" -eq 0 ] && { echo "all passed"; exit 0; } || { echo "$fails failed"; exit 1; }
