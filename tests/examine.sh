#!/usr/bin/env bash
# Checks that the owner can have a topic or a project looked back over in a conversation
# (#65; by the converse skill since #55): converse, carried by the plugin beside close,
# keeps apart whose claim is whose, gives what the synthesis and the digest gave, writes
# nothing, and leaves what they keep to close. Also checks that sessions have two roles
# and no command in bin/brain starts an agent, while its other commands still work.
#
#   tests/examine.sh
set -uo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SKILLS=plugins/rethread/skills
E=$SKILLS/converse/SKILL.md
C=$SKILLS/close/SKILL.md
W="What the owner has"
fails=0
pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n     %s\n' "$1" "$2"; fails=$((fails+1)); }
has() { # has <file> <label> <fixed string>
  if grep -qF -- "$3" "$REPO/$1" 2>/dev/null; then pass "$2"; else fail "$2" "not in $1: $3"; fi
}
under() { # under <file> <label> <heading> <fixed string>
  if grep -qF -- "$4" <<<"$(awk -v h="## $3" '$0==h{on=1;next} on&&/^## /{exit} on' "$REPO/$1" 2>/dev/null)"; then pass "$2"
  else fail "$2" "not under '## $3' in $1: $4"; fi
}
sub() { # sub <file> <label> <### heading> <fixed string>
  if grep -qF -- "$4" <<<"$(awk -v h="### $3" '$0==h{on=1;next} on&&/^##+ /{exit} on' "$REPO/$1" 2>/dev/null)"; then pass "$2"
  else fail "$2" "not under '### $3' in $1: $4"; fi
}

# --- carried by converse, kept out of other sessions, and only when asked ------------
desc="$(sed -n 's/^description: //p' "$REPO/$E" 2>/dev/null | head -1)"
for w in "Use in every conversation in a session of the rethread folder" "what the owner has on a topic or where a project stands"; do
  case "$desc" in *"$w"*) pass "converse's description says: $w" ;;
    *) fail "converse's description says: $w" "$desc" ;; esac
done
under "$E" "looking back does nothing outside the rethread folder" "Where this applies" "Anywhere else"
under "$E" "looking back is done only when asked" "$W" "Do it when the owner asks, and at no other time"
under "$E" "looking back is never offered" "$W" "don't offer it"
under plugins/rethread/rules/AGENTS.md "AGENTS.md sends a session without converse to its master" "Conversations" "$E"

# --- with no reach it says it can't ------------------------------------------------
under "$E" "with no reach it says so in settled words" "$W" "I can't look: I can't reach the rethread folder from here."
under "$E" "with no reach it stands nothing in for the rethread folder" "$W" "Cowork's memory"

# --- a topic: whose claim is whose, dated and linked ---------------------------------
sub "$E" "it takes any period" "A topic" "period"
for group in "**Settled**" "**Learned**" "**Sources**"; do
  sub "$E" "the answer keeps apart $group" "A topic" "$group"
done
sub "$E" "every claim has its date and a link" "A topic" "its date and a link"
sub "$E" "a claim from a source is given back as WIKI.md says" "A topic" "*Tagging claims*"
sub "$E" "a saved source is read, distilled or not" "A topic" "*Finding a saved source*"
sub "$E" "what they thought before is read in older conclusions" "A topic" "\`note-*.md\` and \`learning-*.md\`, in \`raw/\` or \`archive/\`"
sub "$E" "a project with account memory off stays out of one with it on" "A topic" "account_memory: on"
sub "$E" "what a conclusion settled isn't stale for its age" "A topic" "never stale for its age"
sub "$E" "older distilled sources are read too" "A topic" "*Older distilled sources*"
for part in "**Themes**" "**Open questions**" "**Went quiet**" "**Possibly stale**"; do
  sub "$E" "it points out: $part" "A topic" "$part"
done
sub "$E" "a replaced entry is not called stale" "A topic" "superseded_by"
sub "$E" "sources are read for stale claims" "A topic" "sources/"

# --- a project, cold -----------------------------------------------------------------
for part in "**What this is**" "**Current state**" "**Decisions**" "**Open questions / blocked on**" "python3 scripts/next-steps open <name>"; do
  sub "$E" "a project gives: $part" "A project" "$part"
done
for part in "Read the README first and merge" "_nothing yet_" "Unresolved:" \
            "\`WIKI.md\` *Tagging claims*" "so the list stays one list" \
            "The project's \`next/\` isn't part of it"; do
  sub "$E" "a README change follows: $part" "A project" "$part"
done

# --- it writes nothing; what the owner keeps goes through close ------------------------------
sub "$E" "looking back changes nothing in the rethread folder" "Writing nothing" "Looking back changes nothing in the rethread folder"
sub "$E" "what they keep goes through close" "Writing nothing" "\`close\`"
under "$C" "close lists a README change" "The list" "- README change"
under "$C" "a README change is made only as converse says" "Keeping it" "\`converse\` skill (*A project*)"
sub "$E" "a README change takes the lock and a backup" "A project" "take the lock and the backup, and release the lock, as \`AGENTS.md\` *Writing entries* says"

# --- two roles, and nothing starts an agent --------------------------------------------
under plugins/rethread/rules/AGENTS.md "AGENTS.md has the curator" "Two roles" "| **Curator**"
under plugins/rethread/rules/AGENTS.md "AGENTS.md has the maintainer" "Two roles" "| **Maintainer**"
stale="$(git -C "$REPO" grep -nilE 'the processor|processors? (run|session|role)|role: processor|project-digest|weekly-synthesis|bin/brain (synthesis|digest)' -- . ':!tests/examine.sh')"
if [ -z "$stale" ]; then pass "nothing names the retired role, its prompts or its commands"
else fail "nothing names the retired role, its prompts or its commands" "$(echo $stale)"; fi
for f in plugins/rethread/rules/prompts/project-digest.md plugins/rethread/rules/prompts/weekly-synthesis.md; do
  [ ! -e "$REPO/$f" ] && pass "$f is gone" || fail "$f is gone" "still there"
done
has plugins/rethread/rules/AGENTS.md "neither writing entries nor looking back moves a step" "looking back never opens or closes a step"

S="$(mktemp -d)"; trap 'rm -rf "$S"' EXIT
B="$S/brain"; mkdir -p "$B/projects/sample/content" "$B/raw" "$B/wiki" "$B/archive" "$S/path"
cp -R "$REPO/bin" "$B/bin"
mkdir -p "$B/plugins/rethread" && cp -R "$REPO/plugins/rethread/scripts" "$B/plugins/rethread/"
# A clone that bin/brain setup marked, so bin/brain where names it (#140).
git -C "$B" init -q; echo "# a rethread folder" > "$B/BRAIN.md"; "$B/bin/brain" where "$B" >/dev/null 2>&1
printf '# Sample\n\n**Status:** active\n\nWhat this is.\n' > "$B/projects/sample/content/README.md"
printf '# Some entry\n\nA claim, as of 2026-10-01.\n' > "$B/wiki/some-entry.md"
printf '#!/usr/bin/env bash\necho called >> "%s/calls"\n' "$S" > "$S/path/claude"
chmod +x "$S/path/claude"
brain() { (cd "$S" && PATH="$S/path:$PATH" BRAIN_BACKUP_DIR="$S/backups" \
  BRAIN_SKILL_COPIES="$S/none" "$B/bin/brain" "$@") > "$S/out" 2>&1; }
for cmd in synthesis digest; do
  brain "$cmd" sample; rc=$?
  if [ "$rc" -ne 0 ] && [ ! -e "$S/calls" ] && grep -q "converse skill" "$S/out"; then
    pass "bin/brain $cmd starts nothing and says where the job went"
  else fail "bin/brain $cmd starts nothing and says where the job went" "exit $rc: $(cat "$S/out")"; fi
  brain help
  if grep -q "$cmd" "$S/out"; then fail "bin/brain help no longer offers $cmd" "still listed"
  else pass "bin/brain help no longer offers $cmd"; fi
done
brain backup; rc=$?
if [ "$rc" -eq 0 ] && grep -q 'content/README.md' <<<"$(tar -tzf "$S"/backups/second-brain-*.tgz 2>/dev/null)"; then
  pass "bin/brain backup still snapshots content"
else fail "bin/brain backup still snapshots content" "exit $rc: $(cat "$S/out")"; fi
brain publish; rc=$?
if [ "$rc" -ne 0 ] && [ ! -e "$B/site" ] && grep -q "build a page" "$S/out"; then
  pass "bin/brain publish renders nothing and says where the job went"
else fail "bin/brain publish renders nothing and says where the job went" "exit $rc: $(cat "$S/out")"; fi
brain help
if grep -q publish "$S/out"; then fail "bin/brain help no longer offers publish" "still listed"
else pass "bin/brain help no longer offers publish"; fi
brain skills; rc=$?
if [ "$rc" -eq 0 ] && ! grep -q "unknown command" "$S/out" && [ ! -e "$S/calls" ]; then pass "bin/brain skills still runs, and nothing started an agent"
else fail "bin/brain skills still runs, and nothing started an agent" "exit $rc: $(cat "$S/out")"; fi

echo
[ "$fails" -eq 0 ] && { echo "all passed"; exit 0; } || { echo "$fails failed"; exit 1; }
