#!/usr/bin/env bash
# Checks Intake's end-of-chat project offer (#9), and that no other
# project makes it.
#
#   tests/intake-offer.sh
set -uo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
fails=0
pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n     %s\n' "$1" "$2"; fails=$((fails+1)); }

intake=INTAKE.md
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
says "nothing is filed without the owner's yes" "only on their yes"
says "conclusions are saved after the answer" "after they answer"

# --- each answer has somewhere to go --------------------------------------------
says "an existing project gets the conclusions" "that project's folder name"
says "a new project hands off to the project setup" "prompts/adding-a-project.md"
says "leaving it files under intake" "**Leave it in Intake:** \`intake\`"
says "a next step settled in the chat waits for the same answer" "next step settled in the chat waits for the same answer"
says "a next step left in Intake goes to Intake's next/" "left in Intake, it goes to \`projects/intake/next/\`"
says "a next step for another project goes to its next/, as AGENTS.md says" "to that project's \`next/\`, as \`AGENTS.md\` *Next steps* says"

# --- what is worth keeping waits for the answer too (#7) -------------------------
for f in "AGENTS.md|Only an Intake chat waits, for the owner's answer to its closing offer" \
         "$intake|waits for the owner's answer to the closing offer"; do
  if grep -qF -- "${f#*|}" "$REPO/${f%%|*}"; then pass "${f%%|*} says an Intake chat waits for the answer"
  else fail "${f%%|*} says an Intake chat waits for the answer" "not found: ${f#*|}"; fi
done

# --- the capture recipe lets a project's instructions choose another -----------
if grep -qE "^project:.*unless its instructions" "$REPO/plugins/rethread/skills/save/SKILL.md"; then
  pass "capture's project line lets a project's instructions choose another"
else
  fail "capture's project line lets a project's instructions choose another" \
    "the save skill's project: line has no exception for a project's instructions"
fi

# translate names the project a conclusion was saved under, not where it was held
if grep -qF "Cowork conversation in <project>" "$REPO/prompts/translate.md"; then
  fail "translate doesn't say a conclusion was held in the project it was filed under" \
    "prompts/translate.md still writes \"Cowork conversation in <project>\""
else
  pass "translate doesn't say a conclusion was held in the project it was filed under"
fi

# --- chats inside a project are not asked ---------------------------------------
for f in "$REPO/templates/project-INSTRUCTIONS.md" "$REPO/AGENTS.md"; do
  rel="${f#$REPO/}"
  if grep -qiF -e "$heading" -e "leave it in Intake" "$f"; then
    fail "$rel doesn't make the Intake offer" "only $intake may"
  else
    pass "$rel doesn't make the Intake offer"
  fi
done

echo
[ "$fails" -eq 0 ] && { echo "all passed"; exit 0; } || { echo "$fails failed"; exit 1; }
