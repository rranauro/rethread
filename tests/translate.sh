#!/usr/bin/env bash
# Checks that translate is a job over the one file it is handed (#37):
# prompts/translate.md processes that file alone, safely re-runnable, relying on
# nothing its caller did, and says what a filing run may write and why (#39);
# bin/brain translate is retired, since the saving session files (#39). Also
# checks the terms
# "conclusion", "source" and "filing" are defined where every role reads them.
#
#   tests/translate.sh
set -uo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
fails=0
pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n     %s\n' "$1" "$2"; fails=$((fails+1)); }

# --- bin/brain translate is retired (#39) ---------------------------------------
# The session that saved a conclusion files it (AGENTS.md *Filing*),
# so no command does it. Asked to, bin/brain says where
# filing went and starts nothing.
S="$(mktemp -d)"
trap 'rm -rf "$S"' EXIT
B="$S/brain"
mkdir -p "$B/bin" "$B/raw"
cp "$REPO/bin/brain" "$B/bin/brain"
printf 'one\n' > "$B/raw/note-one-2026-11-20.md"
(cd "$S" && BRAIN_BACKUP_DIR="$S/backups" "$B/bin/brain" translate raw/note-one-2026-11-20.md) > "$S/out" 2>&1; rc=$?
if [ "$rc" -ne 0 ] && [ ! -e "$S/backups" ] && [ -f "$B/raw/note-one-2026-11-20.md" ]; then
  pass "bin/brain translate starts nothing and changes nothing"
else fail "bin/brain translate starts nothing and changes nothing" "exit $rc: $(cat "$S/out")"; fi
if grep -qF "AGENTS.md *Filing*" "$S/out"; then pass "bin/brain translate points at where filing went"
else fail "bin/brain translate points at where filing went" "$(cat "$S/out")"; fi
if "$B/bin/brain" help | grep -q "translate"; then fail "bin/brain help no longer offers translate" "still listed"
else pass "bin/brain help no longer offers translate"; fi

# --- the prompt: one file, safe to re-run, self-contained ----------------------
T="$REPO/prompts/translate.md"
says() {  # label, phrase that must appear in prompts/translate.md
  if grep -qiF -- "$2" "$T"; then pass "translate says $1"
  else fail "translate says $1" "'$2' not in prompts/translate.md"; fi
}
if grep -qiF "Read everything in" "$T"; then fail "translate no longer reads all of raw/" "still says 'Read everything in'"
else pass "translate no longer reads all of raw/"; fi
says "it processes only the file it is handed" "Process only the file you are handed"
says "every other waiting file is left as it is" "Leave every other file in \`raw/\` as it is"
says "it stops when no file was handed" "If no file was named"
says "a file no longer waiting changes nothing" "no longer in \`raw/\`"
says "running it again adds nothing twice" "Nothing is added twice"
says "it relies on nothing its caller did" "relies on nothing its caller did"
says "what it needs to run" "## What a run needs"
says "a conclusion keeps the date the owner decided" "the date the owner decided"
says "a conclusion is never stale for age" "never marked stale for its age"
says "the report names the entry and the decision" "the project decision it added or merged into"
says "a source is turned away to be distilled (#38)" "waits to be distilled"

# The write limit is a rule the session follows, with its reason (#39).
limit="$(sed -n '/^## What a run needs/,/^## /p' "$T")"
for w in '`/wiki`' '`/archive`' '`projects/<name>/content/`' 'backup' 'lock'; do
  case "$limit" in *"$w"*) pass "the write limit names $w" ;;
    *) fail "the write limit names $w" "not under ## What a run needs" ;; esac
done
case "$limit" in *"writes nothing outside"*) pass "translate says a filing run writes nothing outside them" ;;
  *) fail "translate says a filing run writes nothing outside them" "no 'writes nothing outside' under ## What a run needs" ;; esac
case "$limit" in *"because"*) pass "the write limit gives its reason" ;;
  *) fail "the write limit gives its reason" "no 'because' under ## What a run needs" ;; esac

# --- a learning is filed as learned, never as the owner's position (#59) --------------
learnings="$(sed -n '/^## Learnings/,/^## /p' "$T")"
for w in 'source: learning' 'WIKI.md` *Learned claims*' '`said:`' 'never goes under a project' \
         'twice' 'duplicate' 'stopped partway' 'turn it away'; do
  case "$learnings" in *"$w"*) pass "translate's learning rule says: $w" ;;
    *) fail "translate's learning rule says: $w" "not under ## Learnings" ;; esac
done
conclusions="$(sed -n '/^## Conclusions/,/^## /p' "$T")"
for w in 'settles a learning' 'stays unsettled' 'in place of what they settled before'; do
  case "$conclusions" in *"$w"*) pass "translate's conclusion rule says: $w" ;;
    *) fail "translate's conclusion rule says: $w" "not under ## Conclusions" ;; esac
done
# Whoever reads the wiki back says whose claim a learning is.
answer="$(grep -F '**Answer questions**' "$REPO/AGENTS.md")"
case "$answer" in *'labelled `Learned`'*'WIKI.md` *Learned claims*'*'never as their position'*) pass "answering never presents a learning as the owner's position" ;;
  *) fail "answering never presents a learning as the owner's position" "not in AGENTS.md's Answer questions line" ;; esac
back="$(sed -n '/^## Learned claims/,/^## /p' "$REPO/WIKI.md" | grep -F 'Giving one back')"
case "$back" in *"never the owner's position"*'who said it and when'*) pass "WIKI.md says how a learned claim is given back" ;;
  *) fail "WIKI.md says how a learned claim is given back" "not under ## Learned claims" ;; esac
says "a name and a source: line that disagree are not filed" "must agree"
says "a file that fits neither kind is turned away" "turn the file away"
if sed -n '/^## Filing$/,/^## /p' "$REPO/AGENTS.md" | grep -qF 'turns away before writing anything'; then
  pass "a file turned away doesn't stop the rest from filing"
else fail "a file turned away doesn't stop the rest from filing" "not under ## Filing in AGENTS.md"; fi
if grep -qF 'archived `learning-*.md` is the same claim without its label' "$REPO/WIKI.md"; then
  pass "an archived learning is given back as a learning"
else fail "an archived learning is given back as a learning" "not in WIKI.md"; fi

# --- the owner sees the change before it is written (#4) ------------------------
# A run is two parts: propose writes nothing and says what filing would change;
# write runs after the owner's yes, writes that change, and checks first that the
# earlier wording shown is still there.
pw="$(sed -n '/^## Propose, then write/,/^## /p' "$T")"
for w in '**Propose** writes nothing' 'GLOSSARY.md` *Proposed change*' 'added, rewritten or removed' \
         'earlier wording, word for word, beside the new' 'label changed in another entry' \
         'frontmatter, the index line, the *As of* line and the `## Source` line' \
         'with nothing to approve' 'as if those before it had landed as proposed' \
         "**Write** runs only after the owner's yes" 'still there word for word' 'an entry shown as new' \
         'write nothing for this file: it stays waiting' 'A next-step conclusion has no proposed change' \
         'Before writing anything, check every entry' 'show the step itself in its place'; do
  case "$pw" in *"$w"*) pass "translate's propose and write say: $w" ;;
    *) fail "translate's propose and write say: $w" "not under ## Propose, then write" ;; esac
done
says "the report names a file left waiting because an entry changed" "changed since it was shown"

# --- the terms are defined once, and used ---------------------------------------
# GLOSSARY.md holds the definitions (#42); tests/glossary.sh checks no other file does.
for term in "**Conclusion**:" "**Learning**:" "**Source**:" "**Filing**:" "**Proposed change**:"; do
  if grep -qF -- "$term" "$REPO/GLOSSARY.md"; then pass "GLOSSARY.md defines ${term%:}"
  else fail "GLOSSARY.md defines ${term%:}" "not in GLOSSARY.md"; fi
done
if sed -n '/^## What waits in raw/,/^## /p' "$REPO/README.md" | grep -qF "GLOSSARY.md"; then
  pass "README's What waits in raw points at the glossary"
else fail "README's What waits in raw points at the glossary" "no GLOSSARY.md under '## What waits in raw'"; fi
raw_notes="$(git -C "$REPO" grep -niE 'raw notes?([^a-z]|$)' -- AGENTS.md README.md CLAUDE.md WIKI.md prompts templates projects)"
if [ -z "$raw_notes" ]; then pass "no instruction calls what waits in raw/ a raw note"
else fail "no instruction calls what waits in raw/ a raw note" "$raw_notes"; fi

[ "$fails" -eq 0 ] || { printf '\n%d failed\n' "$fails"; exit 1; }
printf '\nall passed\n'
