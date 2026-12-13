#!/usr/bin/env bash
# Checks that a conversation keeps one thing, the entry (#54): at close the owner
# sees what each entry would get, earlier wording beside the new, and on their
# yes it is written then, after a backup, with nothing left waiting; a no is final;
# every claim is tagged as decided or as said by a named source; a source stays as
# it was saved. And that filing, translating and distilling are gone: no rule,
# prompt or skill describes them as a step, and their prompts and commands are gone.
#
#   tests/entries.sh
set -uo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
fails=0
pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n     %s\n' "$1" "$2"; fails=$((fails+1)); }
# says <label> <text> <fixed string>
says() { case "$2" in *"$3"*) pass "$1" ;; *) fail "$1" "missing: $3" ;; esac; }
section() { # section <file> <heading>: the lines under it, to the next heading of its level
  local level="${2%% *}"
  awk -v h="$2" -v l="$level " '$0==h{on=1;next} on&&index($0,l)==1&&substr($0,length(l)+1,1)!="#"{exit} on' "$REPO/$1"
}

AGENTS="$(section plugins/rethread/rules/AGENTS.md '## Writing entries')"
CLOSE=plugins/rethread/skills/close/SKILL.md
SAVE=plugins/rethread/skills/converse/SKILL.md

# --- the retired prompts, skill and commands are gone ------------------------------
for f in plugins/rethread/rules/prompts/translate.md plugins/rethread/rules/prompts/distill.md \
         .claude/skills/distill; do
  if [ -e "$REPO/$f" ]; then fail "$f is gone" "still there"; else pass "$f is gone"; fi
done
if [ -z "$(sed -n '/^## Filing$/p' "$REPO/plugins/rethread/rules/AGENTS.md")" ]; then pass "AGENTS.md has no Filing section"
else fail "AGENTS.md has no Filing section" "'## Filing' is still there"; fi
if [ -n "$AGENTS" ]; then pass "AGENTS.md has a Writing entries section"
else fail "AGENTS.md has a Writing entries section" "no '## Writing entries'"; fi

# bin/brain translate and distill start nothing and say where the work went.
S="$(mktemp -d)"
trap 'rm -rf "$S"' EXIT
B="$S/brain"
mkdir -p "$B/bin" "$B/raw"
cp "$REPO/bin/brain" "$B/bin/brain"
printf 'one\n' > "$B/raw/link-one-2026-11-20.md"
for cmd in translate distill; do
  (cd "$S" && BRAIN_BACKUP_DIR="$S/backups" "$B/bin/brain" "$cmd" raw/link-one-2026-11-20.md) > "$S/out" 2>&1; rc=$?
  if [ "$rc" -ne 0 ] && [ ! -e "$S/backups" ] && [ -f "$B/raw/link-one-2026-11-20.md" ]; then
    pass "bin/brain $cmd starts nothing and changes nothing"
  else fail "bin/brain $cmd starts nothing and changes nothing" "exit $rc: $(cat "$S/out")"; fi
  if grep -qF "AGENTS.md *Writing entries*" "$S/out"; then pass "bin/brain $cmd points at Writing entries"
  else fail "bin/brain $cmd points at Writing entries" "$(cat "$S/out")"; fi
  if "$B/bin/brain" help | grep -qw "$cmd"; then fail "bin/brain help no longer offers $cmd" "still listed"
  else pass "bin/brain help no longer offers $cmd"; fi
done

# --- no rule, prompt or skill describes filing, translating or distilling as a step --
# Every file a session reads for how rethread runs: the shared rules, every
# skill, the maintainer's instructions, the hooks' README and the page
# built from the rules. The script keeps its name, scripts/filing, for the lock and
# backup; "distilled" names the older distilled sources in sources/; filing a ticket in
# another repo is the owner's, not rethread's.
read_by_sessions=()
while IFS= read -r f; do read_by_sessions+=("$f"); done < <(git -C "$REPO" ls-files -- \
  plugins/rethread/rules \
  '*/SKILL.md' CLAUDE.md DEVELOPING.md skills/README.md .claude plugins/rethread/README.md \
  plugins/rethread/hooks/README.md ':!tests/')
steps() {
  perl -ne 'next if /^_Avoid_:/; print "$ARGV:$.: $1\n" while /(translat\w*|\bdistill(?!ed)\w*|(?<![\/.`])\bfiling\b(?! a ticket)|what is waiting|\bwaiting (?:in|to be)\b[^.]*|\bfiled? what\b|scripts\/filing (?:waiting|filed))/gi' "$@"
}
hits="$(cd "$REPO" && for f in "${read_by_sessions[@]}"; do [ -f "$f" ] && steps "$f"; done)"
if [ -z "$hits" ]; then pass "no rule, prompt or skill describes filing, translating or distilling as a step"
else fail "no rule, prompt or skill describes filing, translating or distilling as a step" "$hits"; fi
# The check finds what it is for, and leaves the words that remain alone.
caught="$(printf '%s\n' 'File what is waiting, by prompts/translate.md.' 'A source is distilled into sources/.' \
  'Run python3 scripts/filing waiting at the start.' 'Distilling cuts it down.' 'Filing happens in Cowork.' \
  'a conclusion waiting to be filed' | steps - | cut -d: -f2 | sort -u | wc -l | tr -d ' ')"
[ "$caught" = 6 ] && pass "the check finds each way of describing them" || fail "the check finds each way of describing them" "found $caught of 6"
left="$(printf '%s\n' 'Run python3 scripts/filing lock "<who>".' 'An older distilled source.' 'The scripts (`filing`, `backup`).' \
  '**Filing a ticket in another repo**' 'the lessons waiting for it' 'the .filing.lock file' | steps -)"
[ -z "$left" ] && pass "the check leaves the lock, older sources and tickets alone" \
  || fail "the check leaves the lock, older sources and tickets alone" "$left"

# --- no session starts by reporting what waits ---------------------------------------
hits="$(cd "$REPO" && grep -nE 'At the start of every session|filing waiting|raw/note-\*\.md` and `raw/learning-\*\.md`' "${read_by_sessions[@]}" 2>/dev/null)"
if [ -z "$hits" ]; then pass "no session starts by reporting conclusions or learnings waiting"
else fail "no session starts by reporting conclusions or learnings waiting" "$hits"; fi

# --- the owner sees the change, earlier wording beside the new, before it is written (#4)
for w in "Nothing reaches the wiki until the owner says yes to what it would write" 'nothing waits in between' \
         'Propose, before the lock.' 'the text added, rewritten or removed, tags included' \
         'with the earlier wording, word for word, beside the new' 'Ask their yes once for all of it' \
         "at close, their yes to the list is that yes" 'Check, then write.' 'still there word for word' \
         'an entry shown as new still doesn'"'"'t exist' 'write nothing to that entry, show what it would write now' \
         'write exactly what was shown' 'Write only `wiki/`' 'python3 scripts/check-wiki' \
         'show nothing it would write and write nothing'; do
  says "Writing entries says: $w" "$AGENTS" "$w"
done
# The backup comes before the write, and is its undo (tests/filing.sh restores one).
for w in 'Take the lock and the backup.' 'Restoring it undoes this write' 'If it fails, write nothing'; do
  says "Writing entries says: $w" "$AGENTS" "$w"
done
backup="$(grep -n 'scripts/filing backup' <<<"$AGENTS" | head -1 | cut -d: -f1)"
write="$(grep -n 'Check, then write' <<<"$AGENTS" | head -1 | cut -d: -f1)"
if [ -n "$backup" ] && [ -n "$write" ] && [ "$backup" -lt "$write" ]; then pass "the backup is taken before the write"
else fail "the backup is taken before the write" "backup at ${backup:-none}, write at ${write:-none}"; fi
# A no leaves the wiki as it was, and nothing is offered again later.
says "a no writes nothing, and is final" "$AGENTS" "**No yes, no write; a no is final.**"
says "a no is not offered at the start of a later session" "$AGENTS" "at the start of a later one: nothing waits"
says "a refused lock keeps nothing, and says so" "$AGENTS" "tell them nothing was kept"

# Close lists each entry with what it would write, and writes it on the one yes.
list="$(section "$CLOSE" '## The list')"
says "close lists each entry with what it would write" "$list" "- entry: each wiki entry the conversation would create or change, with what it would write there"
says "close shows the earlier wording beside the new" "$list" "with the earlier wording, word for word, beside the new"
says "close tags each claim" "$list" '`WIKI.md` *Tagging claims*'
says "close lists a source not yet saved" "$list" "- source: each source the conversation read that isn't saved yet"
for gone in "- conclusion:" "- learning:" "- waiting:" "- distilled source:"; do
  case "$list" in *"$gone"*) fail "close no longer lists $gone" "still in The list" ;; *) pass "close no longer lists $gone" ;; esac
done
keep="$(section "$CLOSE" '## Keeping it')"
says "close writes the entries by Writing entries" "$keep" '**Write the entries** they said yes to, as `AGENTS.md` *Writing entries* says'
says "close saves sources before the entries that link them" "$keep" "1. **Save** each source"
answer="$(section "$CLOSE" "## The owner's answer")"
says "a no to the list leaves nothing waiting" "$answer" "Nothing is left waiting, and nothing is offered at the start of a later session."
says "converse keeps what the owner settles or takes from a source only by Writing entries" "$(section "$SAVE" '## What the owner settles or takes from a source')" \
  'keep it as `AGENTS.md` *Writing entries* says, showing what it would write and writing it on their yes to that'
says "the maintainer keeps one only on the owner's yes to its change" \
  "$(grep -F '**Keeping what you settle or learn:**' "$REPO/CLAUDE.md")" "only on their yes to the words shown"

# --- every claim says where it came from and when (WIKI.md, *Tagging claims*) --------
tagging="$(section plugins/rethread/rules/WIKI.md '## Tagging claims')"
for w in 'ends with exactly one tag' '*(decided YYYY-MM-DD)*' '*(per <who, in what>, said YYYY-MM-DD)*' \
         '`captured YYYY-MM-DD` takes the place of `said YYYY-MM-DD`' 'written as two claims' \
         'The `per` claim stays as it is' "never their position or their decision"; do
  says "WIKI.md's tags say: $w" "$tagging" "$w"
done
says "older entries stay, and no new claim uses their forms" "$(section plugins/rethread/rules/WIKI.md '## Older entries')" "no new claim is written in them"
answer="$(grep -F '**Answer questions**' "$REPO/plugins/rethread/rules/AGENTS.md")"
case "$answer" in *'tagged `decided` is the owner'*'tagged `per` is someone else'*'never as their position'*)
  pass "answering tells a decided claim from a source's" ;;
  *) fail "answering tells a decided claim from a source's" "not in AGENTS.md's Answer questions line" ;; esac

# --- a source is kept as the owner gave it, and stays (tests/sources.sh has the rest) --
says "converse keeps a source where it is saved" "$(section "$SAVE" '## Sources')" "it stays where it is saved, as it is"

# --- the terms ---------------------------------------------------------------------
for term in "**Entry**:" "**Source**:"; do
  if grep -qF -- "$term" "$REPO/plugins/rethread/rules/GLOSSARY.md"; then pass "GLOSSARY.md defines ${term%:}"
  else fail "GLOSSARY.md defines ${term%:}" "not in GLOSSARY.md"; fi
done
# None of these is a kind of thing or a step any more (#56): the entry says what to
# avoid saying for each.
for term in "**Filing**:" "**Distilling**:" "**Conclusion**:" "**Learning**:" "**Lesson**:" "**Proposed change**:"; do
  if grep -qF -- "$term" "$REPO/plugins/rethread/rules/GLOSSARY.md"; then fail "GLOSSARY.md no longer defines ${term%:}" "still there"
  else pass "GLOSSARY.md no longer defines ${term%:}"; fi
done
if section plugins/rethread/rules/README.md '## What raw holds' | grep -qF "GLOSSARY.md"; then
  pass "README's What raw holds points at the glossary"
else fail "README's What raw holds points at the glossary" "no GLOSSARY.md under '## What raw holds'"; fi
raw_notes="$(git -C "$REPO" grep -niE 'raw notes?([^a-z]|$)' -- plugins/rethread/rules README.md CLAUDE.md projects)"
if [ -z "$raw_notes" ]; then pass "no instruction calls a file in raw/ a raw note"
else fail "no instruction calls a file in raw/ a raw note" "$raw_notes"; fi

[ "$fails" -eq 0 ] || { printf '\n%d failed\n' "$fails"; exit 1; }
printf '\nall passed\n'
