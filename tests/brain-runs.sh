#!/usr/bin/env bash
# Checks where bin/brain is said to run: every instruction line that sends the owner to
# a terminal for it also names the Claude Desktop Code tab (confirmed 2026-11-22),
# and no instruction still says filing can't happen from Cowork (#39).
#
#   tests/brain-runs.sh
set -uo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO"
fails=0
pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n     %s\n' "$1" "$2"; fails=$((fails+1)); }

# --- every "terminal" line about bin/brain or translate names the Code tab -----
files=(plugins/rethread/rules/AGENTS.md CLAUDE.md plugins/rethread/rules/README.md DEVELOPING.md plugins/rethread/rules/prompts/*.md plugins/rethread/rules/INTAKE.md \
       plugins/rethread/rules/templates/*.md)
found=0
while IFS=: read -r file line text; do
  case "$text" in *bin/brain*|*[Tt]ranslat*) ;; *) continue ;; esac
  found=$((found+1))
  case "$text" in
    *"Code tab"*) pass "$file:$line names the Code tab beside the terminal" ;;
    *) fail "$file:$line names the Code tab beside the terminal" "says a terminal only" ;;
  esac
done < <(grep -n -i -H terminal "${files[@]}" 2>/dev/null)
[ "$found" -gt 0 ] || fail "some instruction says where bin/brain runs" "no line found"

# --- filing no longer depends on bin/brain (#39) --------------------------------
# Filing is done by the session that saved the conclusion, in Cowork too, so no
# instruction may say it waits for a terminal.
for f in plugins/rethread/rules/AGENTS.md plugins/rethread/rules/INTAKE.md; do
  if grep -qF "not from Cowork" "$f" || grep -qF "Cowork can't run it" "$f"; then
    fail "$f no longer says filing can't happen in Cowork" "it still does"
  else pass "$f no longer says filing can't happen in Cowork"; fi
done

[ "$fails" -eq 0 ] || { printf '\n%d failed\n' "$fails"; exit 1; }
printf '\nall passed\n'
