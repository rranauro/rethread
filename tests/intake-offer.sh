#!/usr/bin/env bash
# Checks Intake's end-of-chat project offer (#9), and that no other
# project makes it.
# Guards: what an install receives: INTAKE.md's end-of-chat project offer.
#
#   tests/intake-offer.sh
set -uo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
fails=0
pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n     %s\n' "$1" "$2"; fails=$((fails+1)); }

intake=plugins/rethread/rules/INTAKE.md
heading="## Ending a chat"

# The offer section of Intake's instructions, heading to next heading.
offer="$(sed -n "/^$heading/,/^## /p" "$REPO/$intake")"

# says <description> <fixed string>
says() {
  case "$offer" in
    *"$2"*) pass "$1" ;;
    *) fail "$1" "not in \"$heading\" of $intake: $2" ;;
  esac
}

# --- Intake ends with one offer -------------------------------------------------
if [ -n "$offer" ]; then pass "Intake's instructions say how a chat ends"
else fail "Intake's instructions say how a chat ends" "no \"$heading\" section in $intake"; fi
says "the choice is made as part of close (#62)" "the \`close\` skill"
says "the offer names the existing projects that fit" "existing projects whose \`name\` and \`description\` fit"
says "the offer includes a new project" "a new project;"
says "the offer includes leaving it in Intake" "leave it in Intake"
says "the offer is made once, even if turned down" "once, and don't repeat it"
says "nothing is written without the owner's yes" "only on their yes"
says "decisions are written after the answer" "after they answer"

# --- each answer has somewhere to go --------------------------------------------
says "an existing project gets the decisions" "that project's folder name"
says "a new project hands off to the project setup" "prompts/adding-a-project.md"
says "leaving it writes them under intake" "**Leave it in Intake:** \`intake\`"
says "a next step settled in the chat waits for the same answer" "next step settled in the chat waits for the same answer"
says "a next step left in Intake goes to Intake's next/" "left in Intake, it goes to \`projects/intake/next/\`"
says "a next step for another project goes to its next/, as AGENTS.md says" "to that project's \`next/\`, as \`AGENTS.md\` *Next steps* says"

# --- what is worth keeping waits for the answer too (#7) -------------------------
for f in "plugins/rethread/rules/AGENTS.md|Only an Intake chat waits, for the owner's answer to its closing offer" \
         "$intake|waits for the owner's answer to the closing offer"; do
  if grep -qF -- "${f#*|}" "$REPO/${f%%|*}"; then pass "${f%%|*} says an Intake chat waits for the answer"
  else fail "${f%%|*} says an Intake chat waits for the answer" "not found: ${f#*|}"; fi
done

# --- chats inside a project are not asked ---------------------------------------
for f in "$REPO/plugins/rethread/rules/templates/project-INSTRUCTIONS.md" "$REPO/plugins/rethread/rules/AGENTS.md"; do
  rel="${f#$REPO/}"
  if grep -qiF -e "$heading" -e "leave it in Intake" "$f"; then
    fail "$rel doesn't make the Intake offer" "only $intake may"
  else
    pass "$rel doesn't make the Intake offer"
  fi
done

echo
[ "$fails" -eq 0 ] && { echo "all passed"; exit 0; } || { echo "$fails failed"; exit 1; }
