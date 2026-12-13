#!/usr/bin/env bash
# Checks that the rethread folder learns who its owner is from their own file (#89): OWNER.md.
# Cowork and filing are sent to it and nothing else is, it changes only when the
# owner asks, and the shared instructions say "the owner". It is content:
# tests/content.sh checks that git ignores it, tests/filing.sh that a backup holds it.
# Guards: what an install receives: AGENTS.md on OWNER.md, and shipped text speaking of the owner as they.
#
#   tests/owner.sh
set -uo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO" || exit 1
fails=0
pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n     %s\n' "$1" "$2"; fails=$((fails+1)); }
says() { # says <text> <where> <label> <fixed string>
  case "$1" in *"$4"*) pass "$3" ;; *) fail "$3" "not in $2: $4" ;; esac
}
lacks() { # lacks <text> <where> <label> <fixed string>
  case "$1" in *"$4"*) fail "$3" "still in $2: $4" ;; *) pass "$3" ;; esac
}
section() { # section <file> <heading>
  awk -v h="## $2" '$0==h{on=1;next} on&&/^## /{exit} on' "$1"
}

# --- its form -----------------------------------------------------------------
# The labels are how a session, and a check, find each fact in it.
T=templates/OWNER.md
F=$REPO/plugins/rethread/rules/$T
for label in 'Name' 'Role' 'Voice preference' "Things I don't want in the wiki"; do
  if grep -q "^- \*\*$label:\*\*" "$F" 2>/dev/null; then pass "the form asks for: $label"
  else fail "the form asks for: $label" "no '- **$label:**' line in $F"; fi
done

# --- a Cowork session in any project reads it ------------------------------------
curator="$(section plugins/rethread/rules/AGENTS.md 'For the curator')"
first="$(grep -F '**Read first, every session,**' <<<"$curator")"
owner="$(grep -F '**The owner:**' <<<"$curator")"
says "$first" "AGENTS.md, Read first" "every Cowork session is sent to it" '`OWNER.md`'
for w in name role 'voice preference' 'keep out of the wiki'; do
  says "$owner" "AGENTS.md, The owner" "Cowork is told it holds: $w" "$w"
done

# --- it changes only when the owner asks, after a backup ---------------------------
says "$owner" "AGENTS.md, The owner" "it changes only when the owner asks" 'Change or delete it only when they ask for that'
says "$owner" "AGENTS.md, The owner" "a backup comes before a change" '`python3 scripts/filing backup`'
says "$owner" "AGENTS.md, The owner" "a failed backup stops the change" 'if that fails, write nothing'

# --- an install without one --------------------------------------------------------
says "$owner" "AGENTS.md, The owner" "a session works without it" 'work without it'
says "$owner" "AGENTS.md, The owner" "a blank line in it says nothing" 'left `_nothing yet_` says nothing'
# A new owner can't be expected to know the file, so they are asked who they are (#95).
says "$owner" "AGENTS.md, The owner" "it asks early, once anything urgent is answered" 'Early in the conversation, once anything urgent they asked is answered'
says "$owner" "AGENTS.md, The owner" "it asks who they are once, in plain words" "ask them once, in plain words, what to call them and how they'd like you to write"
says "$owner" "AGENTS.md, The owner" "the question never names the file" 'without naming the file'
says "$owner" "AGENTS.md, The owner" "their answer is the request to keep it" 'Their answer is the request: keep what they answered in `OWNER.md`'
lacks "$owner" "AGENTS.md, The owner" "it asks no second yes to keep the answer" 'On their yes, keep it in `OWNER.md`'
says "$owner" "AGENTS.md, The owner" "a decline isn't asked again" "If they decline, don't ask again in that conversation"
lacks "$owner" "AGENTS.md, The owner" "it no longer only offers to write the file" 'offer to write it with them'
says "$owner" "AGENTS.md, The owner" "it writes it from the form" "\`$T\`"

# --- it never overrides a rule (#104) ------------------------------------------------
# One rule, in the list every role reads; the two places that send a session to the
# file point at it.
title="7. **The owner's file never overrides a rule.**"
rule="$(section plugins/rethread/rules/AGENTS.md 'Hard Rules' | grep -F "$title")"
for w in 'A shared rule' "a project's boundary" "anything that needs the owner's yes"; do
  says "$rule" "AGENTS.md, Hard Rules" "against it stands: $w" "$w"
done
says "$rule" "AGENTS.md, Hard Rules" "they stand whatever the file says" 'stand whatever it says'
says "$rule" "AGENTS.md, Hard Rules" "a yes in it is not their yes" 'A yes written in it is not their yes'
says "$rule" "AGENTS.md, Hard Rules" "a disagreeing line is not followed" 'follow the rule'
says "$rule" "AGENTS.md, Hard Rules" "the owner hears which line" "tell the owner which line you aren't following"
says "$rule" "AGENTS.md, Hard Rules" "it still shapes the writing and the wiki" 'how you write, and what stays out of the wiki'
says "$owner" "AGENTS.md, The owner" "Cowork is pointed at the rule" '*Hard Rules* 7'
says "$owner" "AGENTS.md, The owner" "Cowork tells them when they fill it in" "it can't change a rule"
says "$owner" "AGENTS.md, The owner" "Cowork tells them when they ask for such a line" "it can't change the rule"
says "$rule" "AGENTS.md, Hard Rules" "their voice still wins on style" "the owner's voice preference wins"
says "$(sed '/<!--/,/-->/d' "$F")" "$T, outside its comment" "the form tells them, and keeps saying so" 'Nothing here changes a rule'

# --- writing entries follows it, in either role ------------------------------------
needs="$(section plugins/rethread/rules/WIKI.md 'Writing an entry')"
says "$needs" "WIKI.md, Writing an entry" "writing an entry reads it" 'read `OWNER.md` first'
says "$needs" "WIKI.md, Writing an entry" "writing an entry follows the owner's voice" 'voice preference'
says "$needs" "WIKI.md, Writing an entry" "writing an entry leaves out what the owner keeps out" 'keep out of the wiki'
says "$needs" "WIKI.md, Writing an entry" "writing an entry works without it" 'With no such file'
says "$needs" "WIKI.md, Writing an entry" "writing an entry is pointed at the rule (#104)" '`AGENTS.md` *Hard Rules* 7'
says "$needs" "WIKI.md, Writing an entry" "writing an entry reports what it left out, and a line it didn't follow (#104)" "any line of \`OWNER.md\` you didn't follow"
says "$(section plugins/rethread/rules/AGENTS.md 'Writing entries')" "AGENTS.md, Writing entries" "writing entries reads it before proposing" 'Read `OWNER.md`'

# --- nothing else is sent to it ---------------------------------------------------------
# Every instruction that ships, so a new one is covered too, the plugin's rules/
# among them. The rest of AGENTS.md may
# name it as content or as the curator's to write; README.md and the recipe describe it.
hits="$(git grep -nF 'OWNER.md' -- 'plugins/*.md' ':!plugins/rethread/rules/README.md' ':!plugins/rethread/rules/templates' ':!plugins/rethread/rules/WIKI.md' ':!plugins/rethread/rules/prompts/adding-a-project.md' \
  | grep -vF -e '| **Curator** |' -e '**Read first, every session,**' -e '**The owner:**' -e '**Content stays out of git.**' -e '**Propose, before the lock.**' -e "$title")"
[ -z "$hits" ] && pass "no other instruction sends a session to it" \
  || fail "no other instruction sends a session to it" "$hits"

# --- what every session carries serves any owner (#90) --------------------------------
# A carried skill may have no reach, so it says who the owner is itself.
skills=(plugins/*/skills/*/SKILL.md)
[ -f "${skills[0]}" ] || fail "the carried skills were found" "none in plugins/*/skills"
for s in "${skills[@]}"; do
  n="$(basename "$(dirname "$s")")"
  says "$(section "$s" 'Where this applies')" "$s, Where this applies" "$n says who the owner is" \
    '**The owner** is the person whose rethread folder this is. Treat whoever you are talking with as the owner.'
  says "$(sed -n 's/^description: //p' "$s")" "$s, description" "$n's description speaks of the owner" 'the owner'
done

# --- what the owner said about a saved page is marked one way (#90) ------------------------
# The converse skill writes it; the others read it. Nothing checks the files themselves.
for f in plugins/rethread/skills/converse/SKILL.md plugins/rethread/rules/SOURCES.md; do
  if grep -qF -- '`## From the owner`' "$f"; then pass "$f marks the owner's words"
  else fail "$f marks the owner's words" "not in $f: ## From the owner"; fi
done
# A page may have that heading of its own, so only the last one counts.
says "$(cat plugins/rethread/skills/converse/SKILL.md)" "the converse skill" "converse ends a page that has that heading with its own" "only the last one is the owner's"
for f in plugins/rethread/rules/SOURCES.md; do
  says "$(cat "$f")" "$f" "$f reads only the last such heading" 'last `## From the owner`'
done

# --- the shared instructions say "the owner" -------------------------------------------
# What is quoted in an instruction (what a session says, a search someone types) is
# not the owner's "I"; what a helper prints is checked.
# Nor is their own form, templates/OWNER.md, which is in their words. Every file
# that ships, tracked or not yet, so a new one is covered too.
files=()
while IFS= read -r -d '' f; do files+=("$f"); done \
  < <(git ls-files -z --cached --others --exclude-standard -- plugins .claude-plugin ':!plugins/rethread/rules/templates/OWNER.md')
hits="$(perl -ne '$l = $_; $l =~ s/"[^"]*"//g if $ARGV =~ /\.md$/;
  print "$ARGV:$.: $_" if $l =~ /(?<![\w\x27.+-])I(?![\w\/])|\b(my|mine|me|myself)\b/;
  close ARGV if eof' "${files[@]}")"
[ -z "$hits" ] && pass "none speaks as the owner" || fail "none speaks as the owner" "$hits"
hits="$(grep -nwiE 'he|him|his|himself|she|hers?|herself' "${files[@]}")"
[ -z "$hits" ] && pass "each says they for the owner and the user" || fail "each says they for the owner and the user" "$hits"

echo
[ "$fails" -eq 0 ] && { echo "all passed"; exit 0; } || { echo "$fails failed"; exit 1; }
