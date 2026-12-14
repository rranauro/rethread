#!/usr/bin/env bash
# Checks that one skill, converse, leads every conversation (#55): the plugin carries
# converse and close in place of discuss, examine and save; converse reads what the
# owner brings at once and keeps it without asking, looks outside facts up with their
# dates, uses the wiki as background, writes nothing when looking back, hands a task to
# an installed add-on, and asks nothing to be kept, since close is the one ask. And
# that no shared rule or plugin skill still asks the owner's yes along the way.
# Guards: what an install receives: the converse skill and what the shared rules say of conversations.
#
#   tests/converse.sh
set -uo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SKILLS=plugins/rethread/skills
CV=$SKILLS/converse/SKILL.md
fails=0
pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n     %s\n' "$1" "$2"; fails=$((fails+1)); }
has() { # has <file> <label> <fixed string>
  if grep -qF -- "$3" "$REPO/$1" 2>/dev/null; then pass "$2"; else fail "$2" "not in $1: $3"; fi
}
lacks() { # lacks <file> <label> <fixed string>
  if grep -qF -- "$3" "$REPO/$1" 2>/dev/null; then fail "$2" "still in $1: $3"; else pass "$2"; fi
}
under() { # under <file> <label> <heading> <fixed string>: in that ## section, its ### ones included
  if grep -qF -- "$4" <<<"$(awk -v h="## $3" '$0==h{on=1;next} on&&/^## /{exit} on' "$REPO/$1" 2>/dev/null)"; then pass "$2"
  else fail "$2" "not under '## $3' in $1: $4"; fi
}

# --- the plugin carries converse and close, and none of the skills it replaces ---------
for s in discuss examine save; do
  if [ -z "$(git -C "$REPO" ls-files -- "$SKILLS/$s")" ] && [ ! -e "$REPO/$SKILLS/$s" ]; then pass "the plugin ships no $s skill"
  else fail "the plugin ships no $s skill" "$SKILLS/$s is still there"; fi
done
for s in converse close; do
  has "$SKILLS/$s/SKILL.md" "the plugin ships the $s skill" "name: $s"
done

# --- it is for every conversation ---------------------------------------------------
desc="$(sed -n 's/^description: //p' "$REPO/$CV" 2>/dev/null | head -1)"
for w in "Lead every conversation" "Use in every conversation in a session of the rethread folder"; do
  case "$desc" in *"$w"*) pass "converse's description says: $w" ;;
    *) fail "converse's description says: $w" "$desc" ;; esac
done

# --- a source the owner brings is read at once, and kept without asking ---------------
S="A source the owner brings"
under "$CV" "a source brought is read at once" "$S" "read it at once"
under "$CV" "a source brought is saved without asking" "$S" "without asking whether to"
under "$CV" "the owner's reason is never asked for" "Sources" "Don't ask for it"
# Saving a source from a project adds its line to the project's README (#3, decided 2026-12-14).
under "$CV" "a saved source gets a line in the project's README" "$S" "add one line for it to that project's \`projects/<name>/content/README.md\`, under its \`## Sources\` section"
under "$CV" "not from outside, which has no project" "$S" "not *Named from outside*, which has none"
under "$CV" "the Sources section is made before Related where there is none" "$S" "make one just before \`## Related\`"
under "$CV" "the line goes newest first" "$S" "at the top of the list, newest first"
under "$CV" "the line links the file in raw/" "$S" "(../../../raw/<file name>)"
under "$CV" "the line needs no yes" "$S" "It needs no yes, like a decision"
under "$CV" "the README is read and merged" "$S" "Read the README first and merge, and change nothing else in it"
under "$CV" "a line that couldn't be written is said so" "$S" "Where the README's line couldn't be written"
under "$CV" "the README line is read back too" "After writing" "read its line in the project's README back too"
under "$CV" "the README line is among what is written without asking" "Leading" "its line under the project README's *Sources*"
has plugins/rethread/rules/templates/project-README.md "the README template has a Sources section" "## Sources"
tmpl="$(grep -nxE '## (Sources|Related)' "$REPO/plugins/rethread/rules/templates/project-README.md" | cut -d: -f2 | tr '\n' ' ')"
[ "$tmpl" = "## Sources ## Related " ] && pass "the template's Sources section comes just before Related" \
  || fail "the template's Sources section comes just before Related" "$tmpl"
has plugins/rethread/rules/AGENTS.md "AGENTS.md says saving a source adds its README line" "adds its line under that project README's *Sources*"
has plugins/rethread/rules/AGENTS.md "AGENTS.md's README rule names Sources" "each source saved from the project under *Sources* as it is saved"
# A next step is never opened mid-conversation (#3).
under "$CV" "a step asked for now is a close" "Leading" "So is asking to add a next step now, or a *Next* item to a README"
under "$CV" "no next/ file is written outside close, and no Next line at all" "Leading" "Never write a file in a \`next/\` folder outside close, and never a *Next* line in a README at all"
# A dated README line is dated by the event (#3).
under "$CV" "a dated README line carries the day of the event" "What the owner has" "carries the day what it says happened or was settled, not the day it is written"
under "$CV" "a day the conversation doesn't show is asked or marked" "What the owner has" "ask on the close item, or mark it"

# --- outside facts are looked up, cited and dated -------------------------------------
O="Outside facts"
under "$CV" "a looked-up claim cites its link" "$O" "its link"
under "$CV" "a looked-up claim gives its date" "$O" "and its date"
under "$CV" "what wasn't looked up is marked from memory" "$O" "from memory"
under "$CV" "a page is only read" "$O" "fill in no form"

# --- the wiki is background, cited by entry and date ----------------------------------
under "$CV" "the wiki is read before answering" "The wiki as background" "\`wiki/INDEX.md\`"
under "$CV" "a wiki claim is cited by its entry and date" "The wiki as background" "the entry, linked, and the date its claim carries"

# --- looking back writes nothing --------------------------------------------------------
under "$CV" "looking back writes nothing" "What the owner has" "writing nothing"
under "$CV" "looking back changes nothing in the rethread folder" "What the owner has" "Looking back changes nothing in the rethread folder"

# --- a task an add-on covers goes to that add-on --------------------------------------
under "$CV" "a task an installed add-on covers is handed to it" "Doing something together" "an installed add-on's skill covers"
under "$CV" "the add-on's skill is used" "Doing something together" "hand it to that skill"

# --- it asks nothing to be kept: close is the one ask ----------------------------------
L="Leading"
under "$CV" "it asks nothing to be kept" "$L" "Ask nothing to be kept"
under "$CV" "asking to keep something now is a close" "$L" "When the owner asks to keep something now, that is a close"
under "$CV" "it asks at most one question a turn" "$L" "at most one question a turn"
under "$CV" "close is the one place the owner approves what is kept" "$L" "the one place the owner is asked to approve what is kept"

# --- no shared rule or plugin skill still asks along the way ---------------------------
rules=(plugins/rethread/rules/AGENTS.md plugins/rethread/rules/GLOSSARY.md plugins/rethread/rules/README.md plugins/rethread/rules/WIKI.md plugins/rethread/rules/SOURCES.md plugins/rethread/rules/INTAKE.md)
while IFS= read -r f; do rules+=("$f"); done < <(git -C "$REPO" ls-files -- plugins/rethread/rules/prompts plugins/rethread/rules/templates "$SKILLS/*/SKILL.md")
for phrase in "ask once whether to save" "Ask them why they're saving it" "On their yes, keep it in \`OWNER.md\`" "with their OK, add it"; do
  hits=""
  for f in "${rules[@]}"; do grep -qiF -- "$phrase" "$REPO/$f" 2>/dev/null && hits="$hits $f"; done
  if [ -z "$hits" ]; then pass "no shared rule or plugin skill says: $phrase"
  else fail "no shared rule or plugin skill says: $phrase" "in:$hits"; fi
done

# --- nothing still sends a session to the save skill ----------------------------------
# Older lines under a dated *Decisions* heading stay as history.
stale="$(git -C "$REPO" grep -nE -- '`save\\?` skill' -- plugins .claude-plugin | grep -vE ':- \*\*[0-9]{4}-[0-9]{2}-[0-9]{2}:')"
if [ -z "$stale" ]; then pass "nothing that ships says the \`save\` skill"
else fail "nothing that ships says the \`save\` skill" "$(cut -d: -f1,2 <<<"$stale" | tr '\n' ' ')"; fi

# --- AGENTS.md: one section for conversations, and looking things up is allowed --------
for m in "$CV" "$SKILLS/close/SKILL.md"; do
  under plugins/rethread/rules/AGENTS.md "AGENTS.md *Conversations* names $m" "Conversations" "$m"
done
for gone in "## Saving" "## Discussing and closing" "## Examining"; do
  if grep -qx -- "$gone" "$REPO/plugins/rethread/rules/AGENTS.md"; then fail "AGENTS.md no longer has $gone" "still there"
  else pass "AGENTS.md no longer has $gone"; fi
done
under plugins/rethread/rules/AGENTS.md "Out of Scope still bars accounts, payments and auth" "Out of Scope" "Anything touching accounts, payments, or auth"
under plugins/rethread/rules/AGENTS.md "Out of Scope allows looking outside facts up" "Out of Scope" "Looking things up to answer a question that turns on outside facts is allowed"
lacks plugins/rethread/rules/AGENTS.md "Out of Scope no longer bars the web unless asked" "Web browsing unless the owner explicitly asks"

echo
[ "$fails" -eq 0 ] && { echo "all passed"; exit 0; } || { echo "$fails failed"; exit 1; }
