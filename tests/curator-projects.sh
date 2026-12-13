#!/usr/bin/env bash
# Checks that a project can be started from an Intake chat with no Claude Code
# session (#6): the curator follows the recipe to create the folder, a project's
# INSTRUCTIONS.md is content, so there is nothing to commit and a backup is the
# undo for it (#84), a session changes one only as the owner asks (#85), and the
# curator still can't change how rethread runs.
#
#   tests/curator-projects.sh
set -uo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
fails=0
pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n     %s\n' "$1" "$2"; fails=$((fails+1)); }

# has <file> <description> <fixed string>
has() {
  if grep -qF "$3" "$REPO/$1"; then pass "$2"
  else fail "$2" "not found in $1: $3"; fi
}
# lacks <file> <description> <fixed string>
lacks() {
  if grep -qF "$3" "$REPO/$1"; then fail "$2" "still in $1: $3"
  else pass "$2"; fi
}

recipe=plugins/rethread/rules/prompts/adding-a-project.md
intake=plugins/rethread/rules/INTAKE.md
skill=.claude/skills/new-project/SKILL.md

# --- Intake can start a project, by the recipe ---------------------------------
has "$intake" "Intake takes \"make this a project\"" "make this a project"
has "$intake" "Intake follows the recipe to set one up" "prompts/adding-a-project.md"
# Intake's folder never gets instructions of its own: they are INTAKE.md (#163).
has "$recipe" "setting Intake up writes only its README" "**Intake's folder, \`projects/intake/\`:**"

# --- the recipe is written for either role -------------------------------------
lacks "$recipe" "the recipe no longer says only Claude Code sets up the repo side" \
  "Claude Code does this side"
has "$recipe" "the recipe says nothing else keeps a copy" "nothing else keeps a copy of it"
has "$skill" "the new-project skill says there is nothing to commit" "nothing to commit"
has "$skill" "the new-project skill writes in the rethread folder it finds" "at the paths of the rethread folder \`bin/brain where\` names"
has "$skill" "the new-project skill checks the declaration where it is" "checks the rethread folder's projects"
for f in "$recipe" "$skill"; do
  lacks "$f" "$f doesn't send a project to a pull request" "pull request"
done

# --- a new owner can answer what they're asked, and follow the app (#95) --------
has "$recipe" "the account-memory question is asked with its reason" \
  "Ask it with its reason, in these words"
has "$recipe" "the app steps are walked one at a time" "one step at a time"
has "$recipe" "each app step waits for the owner before the next" "wait for them to say it's done before the next"
lacks "$recipe" "the app steps are no longer handed over at once" "Hand the owner the app steps below"

# --- an app with one memory switch for the whole app is covered (#32) ----------
# line_has <line regex> <description> <fixed string>...: one line holds each string.
line_has() {
  local line s; line="$(grep -E "$1" "$REPO/$recipe")"
  [ "$(grep -cE "$1" "$REPO/$recipe")" -eq 1 ] || { fail "$2" "'$1' must match exactly one line of $recipe"; return; }
  for s in "${@:3}"; do
    case "$line" in *"$s"*) ;; *) fail "$2" "'$s' not in: $line"; return ;; esac
  done
  pass "$2"
}
# Step 6 is the one place it is described (#66); the other two point to it.
line_has '^6\. \*\*Memory' "the memory step matches the declaration per project, and turns one app-wide switch off, saying why, though recorded" \
  "per project, set it to match the declaration's \`account_memory\`" "one switch for the whole app" "turn it off" "still recorded" "memory is off" "Intake declares \`off\`"
line_has "^- \`account_memory\`" "the declaration's account_memory points to step 6 for an app-wide switch" \
  "one memory switch for the whole app" "*In the Cowork desktop app*, step 6"
line_has "^   - \*\*Account memory:\*\*" "the account-memory question has the owner told what step 6 says of an app-wide switch" \
  "one memory switch for the whole app" "*In the Cowork desktop app*, step 6" "whether or not they know their app yet"
lacks "$recipe" "only step 6 says the answer is still recorded" "the answer is still recorded"
lacks "$recipe" "the project page no longer promises exactly four panels" "with four panels"

# --- what git tracks, and the undo, are recorded --------------------------------
has DEVELOPING.md "DEVELOPING.md says Intake's instructions are in git, and nothing under projects/" "Intake's instructions are in git, as the shared rule \`plugins/rethread/rules/INTAKE.md\`"
has "$recipe" "the recipe says a backup is the undo for the whole folder" "a backup is the undo for both"
has plugins/rethread/rules/AGENTS.md "the hard rules count a project's instructions as content" "and every project's folder) is gitignored"

# --- one Instructions line for every project (#22) -----------------------------
line='Before anything else, use the rethread plugin'"'"'s `read-first` skill, and follow it. If this session has no such skill, say the rethread plugin isn'"'"'t installed, so its rules couldn'"'"'t be read, and that the fix is to install it and start a new session; answer nothing else in this session, and to any later request say only this again.'
has "$recipe" "the recipe gives the one Instructions line every project shares" "$line"
# --- a session on an earlier line tells the owner, with the line to paste (#39) ---
quoted() { grep -E '^ *> ' "$REPO/$1" | sed -E 's/^ *> //' | grep -F 'read-first'; }
if [ "$(quoted plugins/rethread/rules/AGENTS.md)" = "$line" ] && [ "$(quoted "$recipe")" = "$line" ]; then
  pass "AGENTS.md quotes the same Instructions line as step 4, once"
else fail "AGENTS.md quotes the same Instructions line as step 4, once" "AGENTS.md: $(quoted plugins/rethread/rules/AGENTS.md) / step 4: $(quoted "$recipe")"; fi
has plugins/rethread/rules/AGENTS.md "AGENTS.md has a session on an earlier line say its Instructions are out of date" "this project's Instructions are out of date"
has plugins/rethread/rules/AGENTS.md "and say it in its first reply" "in its first reply and before answering what the owner asked"
has plugins/rethread/rules/AGENTS.md "a line pasted from a rendered view still counts as the current one" "Markdown formatting, quote style and spacing aside"
lacks plugins/rethread/rules/AGENTS.md "no project is flagged for a difference in formatting alone" "hold this line word for word"
has "$recipe" "the recipe says such a session now says so itself" "now says so itself, in its first reply"
has "$recipe" "the recipe's check finds a project's INSTRUCTIONS.md naming the cloud host's place for the rules" \
  "grep -n /mnt/skills/ projects/<name>/INSTRUCTIONS.md"
# --- a session that can't read the rules answers nothing else, all session (#40) ---
has "$recipe" "the recipe says a project carrying the line from before #40 gets the new one pasted over it" \
  "A project whose Instructions use the \`read-first\` skill and end \"say the rethread plugin isn't installed, and stop.\"**"
# --- a project carrying the line that named the cloud's path is told what to paste (#27) ---
has "$recipe" "the recipe says a project carrying the earlier line gets the new one pasted over it" \
  "A project whose Instructions name \`/mnt/skills/plugin-files/rethread/rules/AGENTS.md\`"
has "$recipe" "and checks it again afterwards" "then check it as step 9 says"
lacks "$recipe" "the recipe's Instructions line names no project folder" \
  "then projects/<name>/INSTRUCTIONS.md"
lacks "$recipe" "the recipe no longer fills a folder name into the Instructions line" \
  "with the folder name filled in"
lacks "$recipe" "renaming a project no longer changes the Instructions line" \
  "Change the **Instructions** line"
has "$recipe" "the first-folder rule says the Instructions line depends on it" \
  "The Instructions line finds this project's files by that position"

# --- folders are put first by removing and re-adding them (#28) ----------------
lacks "$recipe" "setup no longer says to drag a folder to the top of Context" \
  "drag it to the top"
lacks "$recipe" "renaming no longer says to drag the new folder to the top" \
  "drag the new one to the top"
reorder="remove the folders and add them back in "
n="$(grep -cF "$reorder" "$REPO/$recipe")"
if [ "$n" -ge 2 ]; then pass "setup and renaming both reorder by removing and re-adding"
else fail "setup and renaming both reorder by removing and re-adding" \
  "found $n time(s) in $recipe, want 2: $reorder"; fi

# --- the Cowork project is folded into Intake (#23) ----------------------------
has "$intake" "Intake helps the owner use Cowork well" "## Using Cowork well"
for topic in "how projects are set up" "what Cowork can and can't do" "habits that make a session useful"; do
  has "$intake" "Intake covers $topic" "$topic"
done
has "$intake" "setup changes from Intake go in the recipe" \
  "Changes to how projects are set up** go in \`prompts/adding-a-project.md\`"

# --- the curator still can't change how rethread runs -------------------------
rule="$(sed -n '/^## For the curator/,/^## /p' "$REPO/plugins/rethread/rules/AGENTS.md" | grep -F "How rethread runs isn't yours to change")"
for path in 'the `rethread` plugin' 'scripts' 'prompts/' 'templates/' "\`INTAKE.md\`" 'this file'; do
  case "$rule" in
    *"$path"*) pass "the curator still can't change $path" ;;
    *) fail "the curator still can't change $path" "missing from AGENTS.md, For the curator" ;;
  esac
done
has plugins/rethread/rules/AGENTS.md "the curator may create a new project's INSTRUCTIONS.md" \
  "create a new project's \`INSTRUCTIONS.md\`"

# --- a project's instructions change only as the owner asks (#85) ---------------
rules="$(awk -v h="## A project's instructions" '$0==h{on=1;next} on&&/^## /{exit} on' "$REPO/plugins/rethread/rules/AGENTS.md")"
says() { # says <description> <fixed string>
  case "$rules" in *"$2"*) pass "$1" ;; *) fail "$1" "not under AGENTS.md, A project's instructions: $2" ;; esac
}
says "the rules hold for both roles" "curator or maintainer"
says "they change only when the owner asks for that change" "only when the owner asks for that change"
says "never as a side effect" "never as a side effect of other work"
says "a proposal needs its own yes" "needs a yes of its own"
says "the yes to close's list isn't one" "such as close's list, doesn't cover it"
says "a boundary is shown before and after" "the wording before and after"
says "a boundary changes only on a yes to its wording" "only on their yes to that wording"
says "account memory and mounts count as boundaries" "\`account_memory\` and \`mounts\`"
says "a backup comes before each change" "before each change:** \`python3 scripts/filing backup\`"
says "a failed backup stops the change" "If it fails, or you can't run it, write nothing"
says "Intake's stay the maintainer's" "Intake's are how rethread runs"
says "Cowork never deletes or moves one" "From Cowork, never delete or move one"
for f in "$recipe" "$skill" CLAUDE.md; do
  has "$f" "$f changes instructions as AGENTS.md says" "*A project's instructions*"
done
lacks "$recipe" "fixing a declaration is no longer only Claude Code's" "is Claude Code's to fix"

echo
[ "$fails" -eq 0 ] && { echo "all passed"; exit 0; } || { echo "$fails failed"; exit 1; }
