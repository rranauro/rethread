#!/usr/bin/env bash
# Checks that git holds how rethread runs, never its content. Content can hold
# personal details, so it stays on disk only (README.md, "What's in git").
# Reads git's index, so it also catches a `git add -f` before it is committed.
# Guards: how the plugin is developed and released: git keeping the owner's content out of the repository.
#
#   tests/content.sh
set -uo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO"
fails=0
pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n     %s\n' "$1" "$2"; fails=$((fails+1)); }

# --- nothing tracked is content ---------------------------------------------
# projects/ is content, every file of it: an install's projects live only in its
# rethread folder, and the plugin carries Intake's instructions and the recipe as
# shared rules (INTAKE.md, prompts/adding-a-project.md; #163).
tracked_content=""
while IFS= read -r f; do
  case "$f" in
    OWNER.md|BRAIN.md|RETHREAD.md|next-steps.html|raw/*|wiki/*|archive/*|sources/*|lessons/*|site/*|projects/*|"Claude outputs"/*) tracked_content+="$f"$'\n' ;;
  esac
done < <(git ls-files)
if [ -z "$tracked_content" ]; then pass "git tracks no content, and nothing under projects/"
else fail "git tracks no content, and nothing under projects/" "remove with git rm --cached:
$(printf '%s' "$tracked_content" | sed 's/^/       /')"; fi

# --- new content would be ignored -------------------------------------------
# Paths that don't need to exist: check-ignore judges the rule, not the file.
for p in OWNER.md BRAIN.md RETHREAD.md next-steps.html raw/x.md wiki/x.md archive/x.md sources/x.md lessons/save/x.md site/index.html \
         projects/.gitkeep projects/x.md projects/example/INSTRUCTIONS.md projects/example/content/README.md \
         projects/example/stray-output.md projects/intake/INSTRUCTIONS.md projects/intake/content/README.md \
         .filing.lock.1 .filing.lock.1.released backups/x.tgz "Claude outputs/x.png" \
         bin/__pycache__/frontmatter.cpython-310.pyc; do
  if git check-ignore -q --no-index "$p"; then pass "$p would be ignored"
  else fail "$p would be ignored" "no .gitignore rule covers it"; fi
done

# --- a fresh clone has the shared rules a project needs (#84, #163) ------------
for f in plugins/rethread/rules/INTAKE.md plugins/rethread/rules/prompts/adding-a-project.md plugins/rethread/rules/templates/project-INSTRUCTIONS.md plugins/rethread/rules/templates/project-README.md; do
  if git ls-files --error-unmatch -- "$f" >/dev/null 2>&1; then pass "git tracks $f"
  else fail "git tracks $f" "a fresh clone would not have it"; fi
done
# Nothing tracked points into a project's folder, real or planned, but Intake's,
# which is part of how rethread runs: projects/intake, or projects/brain-intake
# in history, which the check below keeps to dated text. And rethread's, whose
# steps are what the work taught about how rethread runs (#53). The tests make projects
# of their own, and `<name>` in a path is never a real one.
hits="$(git grep -noE '(^|[^A-Za-z])projects/[A-Za-z0-9._-]*[A-Za-z0-9]' -- . ':!tests' \
  | grep -vE 'projects/((brain-)?intake|rethread)$')"
if [ -z "$hits" ]; then pass "nothing tracked points into any project but Intake"
else fail "nothing tracked points into any project but Intake" "$hits"; fi
# Intake's folder is intake (#163). What carries a date is history and keeps the
# name it had then: a line with a date in it, and in a README a dated entry,
# "**The update of <date>**" to the next entry or heading, commands included.
hits="$(git grep -lzF brain-intake -- plugins .claude-plugin | xargs -0 -r awk '
  FNR == 1 { dated = 0 } /^\*\*The update of 20[0-9][0-9]-/ { dated = 1 } /^#+ / { dated = 0 }
  !dated && /brain-intake/ && !/20[0-9][0-9]-[0-9][0-9]-[0-9][0-9]/ { print FILENAME ":" FNR ":" $0 }')"
if [ -z "$hits" ]; then pass "what ships calls Intake's folder intake"
else fail "what ships calls Intake's folder intake" "$hits"; fi

echo
[ "$fails" -eq 0 ] && { echo "all passed"; exit 0; } || { echo "$fails failed"; exit 1; }
