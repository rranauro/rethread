#!/usr/bin/env bash
# Checks that a Claude Code session can be the curator of a project the owner
# picks (#170): the plugin's curate skill asks which project, reads what a Cowork
# session in it reads, stops where a project's boundary keeps the rethread folder from the
# session, and writes nothing of the rethread folder's into a repository it runs in. The
# maintainer stays the maintainer, and the other skills admit a session curate
# made a curator as they admit a Cowork project's.
# Guards: what an install receives: the curate skill and how the other skills admit its curator.
#
#   tests/curate.sh
set -uo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SKILLS=plugins/rethread/skills
K=$SKILLS/curate/SKILL.md
fails=0
pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n     %s\n' "$1" "$2"; fails=$((fails+1)); }
has() { # has <file> <label> <fixed string>
  if grep -qF -- "$3" "$REPO/$1" 2>/dev/null; then pass "$2"; else fail "$2" "not in $1: $3"; fi
}
lacks() { # lacks <file> <label> <fixed string>
  if grep -qF -- "$3" "$REPO/$1" 2>/dev/null; then fail "$2" "still in $1: $3"; else pass "$2"; fi
}
section() { # section <file> <heading>: the lines under it, to the next heading
  awk -v h="## $2" '$0==h{on=1;next} on&&/^## /{exit} on' "$REPO/$1" 2>/dev/null
}
under() { # under <file> <label> <heading> <fixed string>
  if grep -qF -- "$4" <<<"$(section "$1" "$3")"; then pass "$2"
  else fail "$2" "not under '## $3' in $1: $4"; fi
}

# --- the plugin carries it, for Claude Code alone -----------------------------------
has "$K" "curate is a skill the plugin carries" "name: curate"
desc="$(sed -n 's/^description: //p' "$REPO/$K" 2>/dev/null | head -1)"
for w in "Claude Code" "the owner picks" "work on their rethread folder"; do
  case "$desc" in *"$w"*) pass "curate's description says: $w" ;;
    *) fail "curate's description says: $w" "$desc" ;; esac
done
under "$K" "the maintainer stays the maintainer" "Where this applies" "stays the maintainer"
under "$K" "a session already a curator isn't made one again" "Where this applies" "already its curator"

# --- it finds the rethread folder, and the owner picks the project ----------------------------
under "$K" "it finds the rethread folder by save's Reach" "Finding the rethread folder" "*Reach*"
F="Finding the rethread folder"
under "$K" "it looks at the top of the home folder before asking" "$F" "before asking the owner for it, look at the top of the owner's home folder"
under "$K" "it looks for the names brain-names lists" "$F" "\`plugins/rethread/hooks/brain-names\`"
under "$K" "a name may carry a suffix" "$F" "followed by \`-<suffix>\`"
under "$K" "it checks each for a marker" "$F" "(\`RETHREAD.md\` or \`BRAIN.md\`)"
under "$K" "it looks no deeper" "$F" "Look nowhere deeper than that top level"
under "$K" "one found is named in a line" "$F" "Tell the owner, in a line, which folder you found, and go on"
under "$K" "two or more are asked about" "$F" "ask the owner which"
under "$K" "none found, it asks" "$F" "ask the owner for their rethread folder"
under "$K" "with no reach it says it can't" "$F" "I can't reach your rethread folder from here"
under "$K" "it lists the rethread folder's projects" "Picking the project" "\`projects/\`"
under "$K" "the owner picks it, by name or by its folder" "Picking the project" "\`projects/<name>/\`"
under "$K" "it never guesses the project" "Picking the project" "Never guess"
under "$K" "a project whose instructions are a shared rule is read by it" "Picking the project" "stands in for them"

# --- a boundary that keeps the rethread folder away stops it ---------------------------------
under "$K" "it reads the project's instructions before the rest" "The boundaries" "before anything else of the rethread folder's"
under "$K" "it names the boundary that stops it" "The boundaries" "name the boundary"
under "$K" "stopped, it reads and writes nothing more" "The boundaries" "read nothing more of the rethread folder's, and write nothing"

# --- then it reads as a Cowork session in the project does --------------------------
under "$K" "it reads as AGENTS.md For the curator says" "Reading in" "\`AGENTS.md\` *For the curator*"
under "$K" "it starts from the project's README" "Reading in" "\`projects/<name>/content/README.md\`"
under "$K" "it starts from the wiki's index" "Reading in" "\`wiki/INDEX.md\`"
under "$K" "it checks the scripts' copy before the first one" "The scripts' copy" "copy-scripts"
# Nothing of the rethread folder's but projects/ and the instructions is read, and nothing is
# written, before the boundaries are checked: the scripts' copy waits.
order="$(grep -nE "^## (The boundaries|The scripts' copy|Reading in)$|copy-scripts" "$REPO/$K" | cut -d: -f1 | tr '\n' ' ')"
b_line="$(grep -n '^## The boundaries$' "$REPO/$K" | cut -d: -f1)"
first_after="$(grep -nE 'copy-scripts|scripts/filing' "$REPO/$K" | head -1 | cut -d: -f1)"
if [ -n "$b_line" ] && [ -n "$first_after" ] && [ "$first_after" -gt "$b_line" ]; then pass "no script runs before the boundaries are checked"
else fail "no script runs before the boundaries are checked" "lines: $order"; fi
lacks "$K" "reading in reports nothing waiting" "scripts/filing waiting"
under "$K" "it needs no Cowork transcript" "Reading in" "no transcript"
under "$K" "it loads converse while reading in" "Reading in" "Before telling the owner where the project stands, use the \`converse\` skill"
under "$K" "converse is loaded then, not when a source comes up" "Reading in" "not when a source first comes up"

# --- from then on it is that project's curator -------------------------------------
under "$K" "the other skills act in it as in Cowork" "From then on" "as they do in a Cowork session"
under "$K" "nothing is kept only in Claude Code's memory" "From then on" "Claude Code's own memory"
under "$K" "it writes nothing of the rethread folder's into the repository it runs in" "From then on" "Write nothing of the rethread folder's into a repository"
under "$K" "it backs up where the house rules don't guard it" "From then on" "Back up before a change the house rules would have checked, where they don't guard this session"
lacks "$K" "it no longer says the house rules never act in Claude Code" "since they don't act in Claude Code"

# --- it marks the session, so the house rules guard it (#171) -----------------------
under "$K" "it marks the session in a call of its own" "Marking the session" "in a shell call of its own"
under "$K" "the mark comes before any write" "Marking the session" "before anything is written to the rethread folder"
under "$K" "a mark that can't be kept means backing up" "Marking the session" "back up before each change"
mark_line="$(grep -n '^## Marking the session$' "$REPO/$K" | cut -d: -f1)"
if [ -n "$b_line" ] && [ -n "$mark_line" ] && [ -n "$first_after" ] && [ "$b_line" -lt "$mark_line" ] && [ "$mark_line" -lt "$first_after" ]
then pass "the mark comes after the boundaries and before the scripts' copy"
else fail "the mark comes after the boundaries and before the scripts' copy" "boundaries $b_line, mark $mark_line, first script $first_after"; fi
mark="$(section "$K" "Marking the session" | grep -o '`: rethread curator [^`]*`' | head -1 | tr -d '`')"
if [ -n "$mark" ] && python3 -I - "$REPO/plugins/rethread/hooks" "${mark/<name>/retirement}" <<'PY'
import sys; sys.path.insert(0, sys.argv[1]); sys.dont_write_bytecode = True
import house_rules; sys.exit(0 if house_rules.MARK.fullmatch(sys.argv[2]) else 1)
PY
then pass "the mark it makes is the one the house rules know"
else fail "the mark it makes is the one the house rules know" "${mark:-no mark in the skill}"; fi

# --- the other skills admit it (tests/plugin-rules.sh pins their In the rethread folder line) ---
for s in converse close; do
  f=$SKILLS/$s/SKILL.md
  d="$(sed -n 's/^description: //p' "$REPO/$f" | head -1)"
  case "$d" in *"curate skill's in Claude Code"*) pass "$s's description admits it too" ;;
    *) fail "$s's description admits it too" "$d" ;; esac
  lacks "$f" "$s no longer puts every Code session in another repository outside" "(a Code session in another repository,"
done

# close keeps each next step as a file in the next/ of the project the owner chose, in either app (#52)
has "$SKILLS/close/SKILL.md" "close writes each next step as a file in the chosen project's next/" "as a new file in the \`next/\` of the project they chose"
lacks "$SKILLS/close/SKILL.md" "close no longer says a Code session has no project" "from a Code session, which has none of its own"

# --- AGENTS.md's curator rules no longer assume Cowork -------------------------------
under plugins/rethread/rules/AGENTS.md "the project is the one the owner picked through curate" "For the curator" "through the \`curate\` skill"
under plugins/rethread/rules/AGENTS.md "the memory rule covers Claude Code's auto-memory" "For the curator" "Claude Code's auto-memory"
under plugins/rethread/rules/AGENTS.md "a curator in another repository writes nothing of the rethread folder's there" "For the curator" "write nothing of the rethread folder's there"
under plugins/rethread/rules/AGENTS.md "in Claude Code a backup stands in for the house rules" "For the curator" "the undo for what the house rules would have refused"
under plugins/rethread/rules/AGENTS.md "a session in the development repository is still the maintainer" "Two roles" "A session in rethread's development repository is the maintainer"

echo
[ "$fails" -eq 0 ] && { echo "all passed"; exit 0; } || { echo "$fails failed"; exit 1; }
