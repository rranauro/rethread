#!/usr/bin/env bash
# Checks that the owner can talk a saved source through and then keep what came of it
# with one list and one yes (#62): discuss and close are carried by the plugin
# beside save, discussing writes nothing, close keeps nothing without a yes, and
# close and /distill distill by the same prompt. tests/save-skill.sh checks the
# plugin itself, and tests/intake-offer.sh Intake's project choice.
#
#   tests/discuss-close.sh
set -uo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SKILLS=plugins/rethread/skills
fails=0
pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n     %s\n' "$1" "$2"; fails=$((fails+1)); }
has() { # has <file> <label> <fixed string>
  if grep -qF -- "$3" "$REPO/$1" 2>/dev/null; then pass "$2"; else fail "$2" "not in $1: $3"; fi
}
lacks() { # lacks <file> <label> <fixed string>
  if grep -qF -- "$3" "$REPO/$1" 2>/dev/null; then fail "$2" "still in $1: $3"; else pass "$2"; fi
}
section() { # section <file> <heading>: that ## section's text
  awk -v h="## $2" '$0==h{on=1;next} on&&/^## /{exit} on' "$REPO/$1" 2>/dev/null
}
under() { # under <file> <label> <heading> <fixed string>
  if grep -qF -- "$4" <<<"$(section "$1" "$3")"; then pass "$2"
  else fail "$2" "not under '## $3' in $1: $4"; fi
}
description() { sed -n 's/^description: //p' "$REPO/$SKILLS/$1/SKILL.md" 2>/dev/null | head -1; }

# --- carried as save is, and kept out of sessions outside the rethread folder ---------------
for s in discuss close; do
  has "$SKILLS/$s/SKILL.md" "$s is a skill the plugin carries" "name: $s"
  case "$(description "$s")" in
    *"Use only in a session of the rethread folder"*) pass "$s's description keeps it out of sessions outside the rethread folder" ;;
    *) fail "$s's description keeps it out of sessions outside the rethread folder" "$(description "$s")" ;;
  esac
  under "$SKILLS/$s/SKILL.md" "$s does nothing outside the rethread folder" "Where this applies" "Anywhere else"
  under AGENTS.md "AGENTS.md sends a session without $s to its master" "Discussing and closing" "$SKILLS/$s/SKILL.md"
done

# --- discuss: the wiki as background, and nothing written --------------------------
D=$SKILLS/discuss/SKILL.md
under "$D" "discuss finds the source as SOURCES.md says" "Read first" "*Finding a saved source*"
under "$D" "discuss reads what the wiki says on the topic" "Read first" "\`wiki/INDEX.md\`"
under "$D" "discuss says so when it couldn't read the wiki" "What you couldn't read" "I couldn't read the wiki"
under "$D" "discuss changes nothing in the rethread folder" "Writing nothing" "Discussing changes nothing in the rethread folder"
under "$D" "discuss makes no offer to keep anything" "Writing nothing" "Don't offer to keep"

# --- close: one list, one yes ------------------------------------------------------
C=$SKILLS/close/SKILL.md
# Where close says how a save is made outside, it says what save does (#10).
under "$C" "close says a save outside is named as save says" "Where this applies" "or one of its projects, as the \`save\` skill's *Named from outside* says"
under "$C" "an unasked offer is made at most once" "When to close" "at most once in a conversation"
under "$C" "no hook starts it" "When to close" "Nothing else starts it"
for kind in "conclusion" "learning" "next step" "next step for rethread" "distilled source"; do
  under "$C" "the list marks a $kind as one" "The list" "- $kind"
done
# What the work taught about how rethread runs is a next step for the rethread project (#53).
under "$C" "a step for rethread is one for the rethread project" "The list" "as a next step for the \`rethread\` project"
under "$C" "a step for rethread names the skill by its own name" "The list" "Name the skill it is about by its own name"
under "$C" "a step for rethread carries no client, personal or project details" "The list" "no client, personal or project details"
under "$C" "a listed step for rethread says no more than the owner said or agreed to (#148)" "The list" "no more than the owner said or agreed to"
under "$C" "a listed step for rethread shows its heading and body as they will be written (#148)" "The list" "Show its heading and body as they will be written"
under "$C" "what the session would add to one is its own item, for its own yes (#148)" "The list" "is its own item, a step of its own, for its own yes"
under "$C" "it is written to projects/rethread/next/" "Keeping it" "\`projects/rethread/next/\`"
# A rethread folder with no projects/rethread/ gets one the first time such a step is kept.
R="The rethread project"
under "$C" "the first step for rethread sets the project up" "$R" "The first time a next step for rethread is kept in a rethread folder with no \`projects/rethread/\`"
under "$C" "it is set up by the recipe" "$R" "\`prompts/adding-a-project.md\`"
for key in "name: rethread" "mounts: []" "connectors: []" "skills: []" "description:"; do
  under "$C" "its declaration gives $key" "$R" "\`$key"
done
under "$C" "account memory is asked, in the recipe's words" "$R" "in the words step 1 of that recipe gives"
under "$C" "account memory is never defaulted" "$R" "Never default it"
under "$C" "neither file is overwritten" "$R" "Never overwrite either file"
under "$C" "it writes with noclobber" "$R" "set -o noclobber"
under "$C" "the Cowork side is left for later" "$R" "has no Cowork project yet"
# Its purpose, written into INSTRUCTIONS.md, copies no rule every project shares, as tests/projects.sh checks.
copied="$(python3 -I - "$REPO/$C" "$REPO/AGENTS.md" <<'PY'
import re, sys
text = open(sys.argv[1], encoding="utf-8").read()
m = re.search(r'\*What this project is for\*, in `INSTRUCTIONS.md`.*?: "([^"]+)"', text)
if not m:
    print("no purpose found"); sys.exit()
words = lambda t: re.findall(r"[a-z0-9']+", t.lower())
runs = lambda ws: {tuple(ws[i:i + 8]) for i in range(len(ws) - 7)}
print("\n".join(" ".join(r) for r in runs(words(m.group(1))) & runs(words(open(sys.argv[2], encoding="utf-8").read()))))
PY
)"
if [ -z "$copied" ]; then pass "the rethread project's purpose copies no shared rule"
else fail "the rethread project's purpose copies no shared rule" "$copied"; fi
# Nothing is read before a skill runs to override it, and nothing is folded (#53).
while IFS= read -r f; do
  lacks "$f" "$f reads no lessons before it runs" "lessons"
done < <(cd "$REPO" && ls $SKILLS/*/SKILL.md add-ons/*/skills/*/SKILL.md)
under "$C" "nothing is kept without a yes" "The owner's answer" "Keep nothing without the owner's yes"
under "$C" "a yes given before the list isn't one" "The owner's answer" "before they saw the list"
under "$C" "striking an item keeps the rest" "The owner's answer" "Striking an item keeps the rest"
under "$C" "what a README was given as it was settled is not asked about" "What isn't on it" "project's README"
under "$C" "a conversation closed before lists only what came up since" "What isn't on it" "since then"
under "$C" "a list nobody answered closed nothing" "What isn't on it" "closed nothing"
under "$C" "with no reach it shows the list and files nothing" "With no reach" "Show the list"
under "$C" "with no reach it says so in settled words" "With no reach" "None of this is saved. It is still in this conversation."
under "$C" "with no reach it asks for no yes" "With no reach" "Don't ask for a yes"
under "$C" "it distills by the one prompt" "Keeping it" "prompts/distill.md"
under "$C" "it saves by the save skill" "Keeping it" "\`save\` skill"
under "$C" "it files in this session" "Keeping it" "*Filing*"
under "$C" "what can't be filed is reported and still waiting" "Keeping it" "still waiting"
under "$C" "a project may add its own choice" "The list" "project's own instructions"
under "$C" "that choice is made once" "The list" "a later close goes by the answer they gave"
under "$C" "nothing is asked after their yes" "The list" "nothing else is asked after their yes"
under "$C" "a choice a project adds is enough to offer close" "When to close" "a choice a project adds"
under "$C" "a source only saved can still be distilled" "What isn't on it" "A source only saved can still be listed"
under "$C" "only a source waiting in raw/ is listed to be distilled" "The list" "waiting in \`raw/\`"

# --- the list shows how filing would change the wiki (#4) ---------------------------
under "$C" "each conclusion and learning shows its proposed change" "The list" "Show each conclusion, learning and waiting item with its proposed change"
under "$C" "the list includes what is already waiting to be filed" "The list" "already waiting in \`raw/\`"
under "$C" "one yes covers saving and filing" "The owner's answer" "saving each item and filing its proposed change"
under "$C" "a no to the change leaves the item saved and waiting" "The owner's answer" "keeps it saved and waiting"
under "$C" "a changed item is shown its new proposed change before it is filed" "The owner's answer" "show its new proposed change"
under "$C" "filing at close asks no second yes" "Keeping it" "don't ask again"
lacks "$C" "a waiting conclusion is no longer left off the list" "whether filed yet or still waiting in \`raw/\`"

# --- one way of distilling, for close and /distill ---------------------------------
P=prompts/distill.md
has .claude/skills/distill/SKILL.md "/distill distills by the prompt" "$P"
for cmd in 'scripts/filing lock' 'scripts/filing backup' 'scripts/archive-file' 'scripts/check-sources' 'scripts/filing unlock'; do
  has "$P" "the prompt runs $cmd" "$cmd"
  # one copy of the steps
  lacks .claude/skills/distill/SKILL.md "/distill has no second copy of the step $cmd" "$cmd"
  lacks "$C" "close has no second copy of the step $cmd" "$cmd"
done
has "$P" "a refused lock is never released" "don't unlock"
has "$P" "a failed backup still releases the lock" "a failed backup included"
has "$P" "a run that stopped partway can be finished" "stopped partway"
has "$P" "a distilled source holds nothing from the discussion" "not what was said about it"
has CLAUDE.md "the maintainer may distill at close" "keeping a distilled source at close"
for f in AGENTS.md README.md; do
  has "$f" "$f points at the distill prompt" "$P"
done
lacks AGENTS.md "the curator no longer sends every source to a Code session" "When a source is waiting, tell"

# --- save no longer asks about each thing as it comes up ---------------------------
S=$SKILLS/save/SKILL.md
lacks "$S" "save doesn't offer each conclusion as it comes up" "Save this as a conclusion?"
lacks "$S" "save doesn't offer each learning as it comes up" "Keep this as a learning?"
under "$S" "save leaves what came up to close" "A conclusion from the conversation" "\`close\`"
under "$S" "save writes a conclusion only on a yes" "A conclusion from the conversation" "only if the owner says yes"

echo
[ "$fails" -eq 0 ] && { echo "all passed"; exit 0; } || { echo "$fails failed"; exit 1; }
