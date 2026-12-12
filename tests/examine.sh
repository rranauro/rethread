#!/usr/bin/env bash
# Checks that the owner can have a topic or a project examined in a conversation (#65):
# examine is carried by the plugin beside close, keeps apart whose claim is whose,
# gives what the synthesis and the digest gave, writes nothing, and leaves what they
# keep to close. Also checks that sessions have two roles and no command in
# bin/brain starts an agent, while its other commands still work.
#
#   tests/examine.sh
set -uo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SKILLS=plugins/rethread/skills
E=$SKILLS/examine/SKILL.md
C=$SKILLS/close/SKILL.md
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

# --- carried as save is, kept out of other sessions, and only when asked -----------
has "$E" "examine is a skill the plugin carries" "name: examine"
desc="$(sed -n 's/^description: //p' "$REPO/$E" 2>/dev/null | head -1)"
for w in "Use only in a session of the rethread folder" "only when the owner asks"; do
  case "$desc" in *"$w"*) pass "examine's description says: $w" ;;
    *) fail "examine's description says: $w" "$desc" ;; esac
done
under "$E" "examine does nothing outside the rethread folder" "Where this applies" "Anywhere else"
under "$E" "examine is never offered" "When" "Don't offer"
under AGENTS.md "AGENTS.md sends a session without examine to its master" "Examining" "$E"

# --- with no reach it says it can't ------------------------------------------------
under "$E" "with no reach it says so in settled words" "With no reach" "I can't examine: I can't reach the rethread folder from here."
under "$E" "with no reach it stands nothing in for the rethread folder" "With no reach" "Cowork's memory"

# --- a topic: whose claim is whose, dated and linked ---------------------------------
under "$E" "it takes any period" "A topic" "period"
for group in "**Settled**" "**Learned**" "**Sources**"; do
  under "$E" "the answer keeps apart $group" "What comes back" "$group"
done
under "$E" "every claim has its date and a link" "What comes back" "its date and a link"
under "$E" "a claim from a source is given back as WIKI.md says" "What comes back" "*Tagging claims*"
under "$E" "a saved source is read, distilled or not" "What to read" "*Finding a saved source*"
under "$E" "what they thought before is read in older conclusions" "What to read" "\`note-*.md\` and \`learning-*.md\`, in \`raw/\` or \`archive/\`"
under "$E" "a project with account memory off stays out of one with it on" "What to read" "account_memory: on"
under "$E" "what a conclusion settled isn't stale for its age" "What comes back" "never stale for its age"
under "$E" "older distilled sources are read too" "What to read" "*Older distilled sources*"
for part in "**Themes**" "**Open questions**" "**Went quiet**" "**Possibly stale**"; do
  under "$E" "it points out: $part" "What comes back" "$part"
done
under "$E" "a replaced entry is not called stale" "What comes back" "superseded_by"
under "$E" "sources are read for stale claims" "What comes back" "sources/"

# --- a project, cold -----------------------------------------------------------------
for part in "**What this is**" "**Current state**" "**Decisions**" "**Open questions / blocked on**" "python3 scripts/next-steps open <name>"; do
  under "$E" "a project gives: $part" "A project" "$part"
done
for part in "Read the README first and merge" "_nothing yet_" "Unresolved:" \
            "\`GLOSSARY.md\` *Decision*" "so the list stays one list" \
            "The project's \`next/\` isn't part of it"; do
  under "$E" "a README change follows: $part" "A project" "$part"
done

# --- it writes nothing; what the owner keeps goes through close ------------------------------
under "$E" "examining changes nothing in the rethread folder" "Writing nothing" "Examining changes nothing in the rethread folder"
under "$E" "what they keep goes through close" "Writing nothing" "\`close\`"
under "$C" "close lists a README change" "The list" "- README change"
under "$C" "a README change is made only as examine says" "Keeping it" "\`examine\`"
under "$E" "a README change takes the lock and a backup" "A project" "take the lock and the backup, and release the lock, as \`AGENTS.md\` *Writing entries* says"

# --- two roles, and nothing starts an agent --------------------------------------------
under AGENTS.md "AGENTS.md has the curator" "Two roles" "| **Curator**"
under AGENTS.md "AGENTS.md has the maintainer" "Two roles" "| **Maintainer**"
stale="$(git -C "$REPO" grep -nilE 'the processor|processors? (run|session|role)|role: processor|project-digest|weekly-synthesis|bin/brain (synthesis|digest)' -- . ':!tests/examine.sh')"
if [ -z "$stale" ]; then pass "nothing names the retired role, its prompts or its commands"
else fail "nothing names the retired role, its prompts or its commands" "$(echo $stale)"; fi
for f in prompts/project-digest.md prompts/weekly-synthesis.md; do
  [ ! -e "$REPO/$f" ] && pass "$f is gone" || fail "$f is gone" "still there"
done
has AGENTS.md "neither filing nor examining moves a step" "examining never opens or closes a step"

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
  if [ "$rc" -ne 0 ] && [ ! -e "$S/calls" ] && grep -qi "examine" "$S/out"; then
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
if [ "$rc" -eq 0 ] && grep -q "Some entry" "$B/site/index.html" 2>/dev/null && grep -q "Sample" "$B/site/index.html"; then
  pass "bin/brain publish still renders the view"
else fail "bin/brain publish still renders the view" "exit $rc: $(cat "$S/out")"; fi
brain skills; rc=$?
if [ "$rc" -eq 0 ] && ! grep -q "unknown command" "$S/out" && [ ! -e "$S/calls" ]; then pass "bin/brain skills still runs, and nothing started an agent"
else fail "bin/brain skills still runs, and nothing started an agent" "exit $rc: $(cat "$S/out")"; fi

echo
[ "$fails" -eq 0 ] && { echo "all passed"; exit 0; } || { echo "$fails failed"; exit 1; }
