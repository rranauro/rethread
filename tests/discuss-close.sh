#!/usr/bin/env bash
# Checks that the owner can talk a source through and then keep what came of it
# with one list and one yes (#62): converse (#55) and close are carried by the plugin,
# talking writes nothing but the source brought, and close keeps nothing without a yes.
# tests/save-skill.sh checks the plugin itself, tests/converse.sh how converse leads,
# and tests/intake-offer.sh Intake's project choice.
# Guards: what an install receives: the converse and close skills' talk-then-keep flow.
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

# --- carried by the plugin, and kept out of sessions outside the rethread folder ---------------
for s in converse close; do
  has "$SKILLS/$s/SKILL.md" "$s is a skill the plugin carries" "name: $s"
  case "$(description "$s")" in
    *"in a session of the rethread folder"*) pass "$s's description keeps it to sessions of the rethread folder" ;;
    *) fail "$s's description keeps it to sessions of the rethread folder" "$(description "$s")" ;;
  esac
  under "$SKILLS/$s/SKILL.md" "$s does nothing outside the rethread folder" "Where this applies" "Anywhere else"
  under plugins/rethread/rules/AGENTS.md "AGENTS.md sends a session without $s to its master" "Conversations" "$SKILLS/$s/SKILL.md"
done

# --- converse: the wiki as background, and nothing asked to be kept --------------------------
D=$SKILLS/converse/SKILL.md
under "$D" "converse finds a saved source as SOURCES.md says" "A source the owner brings" "*Finding a saved source*"
under "$D" "converse reads what the wiki says on the topic" "The wiki as background" "\`wiki/INDEX.md\`"
under "$D" "converse says so when it couldn't read the wiki" "What you couldn't read" "I couldn't read the wiki"
under "$D" "converse asks nothing to be kept" "Leading" "Never ask whether to save, keep or file anything"
under "$D" "converse makes no offer to keep anything" "Leading" "don't offer to as things come up"

# --- close: one list, one yes ------------------------------------------------------
C=$SKILLS/close/SKILL.md
# Where close says how a save is made outside, it says what save does (#10).
under "$C" "close says a save outside is named as converse says" "Where this applies" "or one of its projects, as the \`converse\` skill's *Named from outside* says"
under "$C" "an unasked offer is made at most once" "When to close" "at most once in a conversation"
under "$C" "no hook starts it" "When to close" "Nothing else starts it"
for kind in "entry" "source" "next step for rethread" "next step" "README change" "content change"; do
  under "$C" "the list marks a $kind as one" "The list" "- $kind"
done
# What the work taught about how rethread runs is a next step for the rethread project (#53).
under "$C" "a step for rethread is one for the rethread project" "The list" "as a next step for the \`rethread\` project"
# What the walk of #3 found close leaving out.
under "$C" "close goes through each source the conversation discussed" "The list" "Go through each source the conversation discussed, saved in it or earlier"
under "$C" "what the owner took from one is a per claim" "The list" "list as a \`per\` claim each thing the owner took up from it"
under "$C" "a source with nothing taken from it gives no claim" "The list" "a source discussed with nothing taken from it gives no claim"
under "$C" "only what they took up is included" "The list" "Include only what they took up"
under "$C" "a content change is for this session's own project" "The list" "for this session's own project, each file in its \`content/\`, README included"
under "$C" "it covers what the conversation made untrue" "The list" "says something this conversation has since made untrue"
under "$C" "a fact corrected in the wiki is fixed in the project's content too" "The list" "a fact the owner corrected, in the wiki too"
under "$C" "close searches the project's content for them" "The list" "search the project's \`content/\` for what the conversation did or corrected"
under "$C" "a dated README line carries the day of the event" "The list" "carries the day what it says happened or was settled, not the day of the close"
under "$C" "content changes are written under the README changes' lock and backup" "Keeping it" "under the same lock and backup as step 4"
under "$C" "a content change changes only what was shown" "Keeping it" "change only what they were shown"
under "$C" "a step's file name is read back before anything links it" "Keeping it" "read each step's file name back: anything that links to it uses that name"
case "$(description close)" in *"other content the conversation made stale"*) pass "close's description names content it made stale" ;;
  *) fail "close's description names content it made stale" "$(description close)" ;; esac
under "$C" "close tells the owner a step for rethread stays in their rethread folder (#79)" "The list" "Say on the item that it stays in this rethread folder, the owner's own record: nothing sends it to rethread's maintainer"
under "$C" "the rethread project's purpose says its steps stay in the folder (#79)" "The rethread project" "They stay in this rethread folder: nothing sends them to rethread's maintainer."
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
copied="$(python3 -I - "$REPO/$C" "$REPO/plugins/rethread/rules/AGENTS.md" <<'PY'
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
done < <(cd "$REPO" && ls plugins/*/skills/*/SKILL.md)
under "$C" "nothing is kept without a yes" "The owner's answer" "Keep nothing without the owner's yes"
under "$C" "a yes given before the list isn't one" "The owner's answer" "before they saw the list"
under "$C" "striking an item keeps the rest" "The owner's answer" "Striking an item keeps the rest"
under "$C" "what a README was given as it was settled is not asked about" "What isn't on it" "project's README"
under "$C" "a conversation closed before lists only what came up since" "What isn't on it" "since then"
under "$C" "a list nobody answered closed nothing" "What isn't on it" "closed nothing"
under "$C" "with no reach it shows the list and writes nothing" "With no reach" "Show the list"
under "$C" "with no reach it says so in settled words" "With no reach" "None of this is saved. It is still in this conversation."
under "$C" "with no reach it asks for no yes" "With no reach" "Don't ask for a yes"
under "$C" "it saves by the converse skill" "Keeping it" "\`converse\` skill (*Sources*)"
under "$C" "it writes the entries in this session" "Keeping it" "*Writing entries*"
under "$C" "what can't be written is reported as only in this conversation" "Keeping it" "still only in this conversation"
under "$C" "a project may add its own choice" "The list" "project's own instructions"
under "$C" "that choice is made once" "The list" "a later close goes by the answer they gave"
under "$C" "nothing is asked after their yes" "The list" "nothing else is asked after their yes"
under "$C" "a choice a project adds is enough to offer close" "When to close" "a choice a project adds"
under "$C" "a source already saved is not listed again" "What isn't on it" "a source already saved"

# --- the list shows how the entries would change (#4, #54, #56) ----------------------
under "$C" "each entry shows what it would write" "The list" "with what it would write there, worked out as"
under "$C" "one yes covers what each entry would get" "The owner's answer" "what each entry would get included"
under "$C" "a no strikes everything and leaves nothing waiting" "The owner's answer" "Nothing is left waiting"
under "$C" "a changed item is shown what it would write now before it is written" "The owner's answer" "show what it would write now"
under "$C" "writing at close asks no second yes" "Keeping it" "don't ask again"

# --- close takes the lock and backup only by Writing entries --------------------------
for cmd in 'scripts/filing lock' 'scripts/filing backup' 'scripts/filing unlock' 'scripts/archive-file'; do
  lacks "$C" "close has no second copy of the step $cmd" "$cmd"
done
lacks plugins/rethread/rules/AGENTS.md "the curator no longer sends every source to a Code session" "When a source is waiting, tell"

# --- converse doesn't ask about each thing as it comes up ---------------------------
S=$SKILLS/converse/SKILL.md
lacks "$S" "converse doesn't offer each conclusion as it comes up" "Save this as a conclusion?"
lacks "$S" "converse doesn't offer each learning as it comes up" "Keep this as a learning?"
under "$S" "converse leaves what came up to close" "What the owner settles or takes from a source" "\`close\`"
under "$S" "from outside, converse writes what was settled only on a yes" "What the owner settles or takes from a source" "writing it on their yes"

echo
[ "$fails" -eq 0 ] && { echo "all passed"; exit 0; } || { echo "$fails failed"; exit 1; }
