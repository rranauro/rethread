#!/usr/bin/env bash
# Checks that the wiki holds to WIKI.md, the definition of an entry — the index
# covers every entry once, every section carries a date or an Unresolved mark,
# every entry's frontmatter is valid, every claim's tag is in one of the two forms
# WIKI.md gives (#54), every learned claim, the older form, is labelled in the one
# form WIKI.md gives (#59) — and that the site renderer doesn't list
# the index as an entry.
#
#   tests/wiki.sh            check the real wiki/, the rethread folder's that
#                            bin/brain where names (#140)
#   tests/wiki.sh <dir>      check another wiki directory
#
# The checks of the wiki itself are scripts/check-wiki's, in the plugin, which a
# session runs after writing entries; this adds the checks of the repo around it.
set -uo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CHECK="$REPO/plugins/rethread/scripts/check-wiki"
WIKI="${1:-}"
fails=0
pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n     %s\n' "$1" "$2"; fails=$((fails+1)); }


# --- the principle is stated, in the settled words -----------------------------
if grep -qF "Wiki = background for the curator. Every claim is dated." "$REPO/README.md"; then
  pass "README states the principle"
else fail "README states the principle" "settled wording not found"; fi

# --- WIKI.md is the one definition of an entry ---------------------------------
# The frontmatter check below takes its keys and atom kinds from WIKI.md's
# *Frontmatter* bullets, so the definition and the check can't drift apart.
# Everything that writes or reads entries points at WIKI.md, and wording only
# the definition should hold appears in no other tracked file.
DEF="$REPO/WIKI.md"
if [ -f "$DEF" ]; then pass "WIKI.md exists"; else fail "WIKI.md exists" "missing"; DEF=/dev/null; fi
KEYS="$(sed -n '/^## Frontmatter/,/^## /p' "$DEF" | grep -E '^- \*\*`' | grep -oE '`[a-z_]+`' | tr -d '`' | sort -u | xargs)"
KINDS="$(sed -n '/^## Frontmatter/,/^## /p' "$DEF" | grep -oE '^  - `[a-z]+` ' | tr -d '` -' | xargs)"
for k in date summary questions atoms; do
  if [[ " $KEYS " == *" $k "* ]]; then pass "WIKI.md defines frontmatter key $k"
  else fail "WIKI.md defines frontmatter key $k" "no '- **\`$k\`**' bullet under *Frontmatter*"; fi
done
if [ -n "$KINDS" ]; then pass "WIKI.md defines atom kinds: $KINDS"
else fail "WIKI.md defines atom kinds" "no '  - \`kind\`' bullets under *Frontmatter*"; fi
# The check carries the definition itself, since a rethread folder may have no
# WIKI.md to read it from (#121), so it must say what WIKI.md says.
defn="$(python3 -I "$CHECK" --definition 2>&1)"
if [ "$(sed -n 1p <<<"$defn" | tr ' ' '\n' | sort | xargs)" = "$KEYS" ] &&
   [ "$(sed -n 2p <<<"$defn" | xargs)" = "$KINDS" ]; then
  pass "scripts/check-wiki checks the keys and atom kinds WIKI.md defines"
else fail "scripts/check-wiki checks the keys and atom kinds WIKI.md defines" "WIKI.md: $KEYS / $KINDS
     check-wiki: $(echo $defn)"; fi
for f in AGENTS.md README.md plugins/rethread/skills/close/SKILL.md plugins/rethread/skills/converse/SKILL.md; do
  if grep -qF "WIKI.md" "$REPO/$f"; then pass "$f points at WIKI.md"
  else fail "$f points at WIKI.md" "no mention of WIKI.md"; fi
done
for phrase in "All claims as of" "As of YYYY-MM-DD" "kind: text (YYYY-MM-DD)" \
              "· updated YYYY-MM-DD" "3 to 5 questions" "frontmatter first" \
              "redacted credential" "*(decided YYYY-MM-DD)*" "*(per <who, in what>, said YYYY-MM-DD)*" \
              "> **Learned, not settled:**" "> **Learned, settled YYYY-MM-DD:**" "Owner: <what they settled"; do
  if ! grep -qiF -- "$phrase" "$DEF"; then fail "WIKI.md says: $phrase" "not in WIKI.md"; continue; fi
  elsewhere="$(git -C "$REPO" grep -liF -- "$phrase" -- . ':!WIKI.md' ':!plugins/rethread/rules' ':!tests/wiki.sh' ':!plugins/rethread/scripts/check-wiki' ':!tests/fixtures/learned' ':!tests/fixtures/tags' ':!tests/entries.sh')"
  if [ -z "$elsewhere" ]; then pass "only WIKI.md says: $phrase"
  else fail "only WIKI.md says: $phrase" "also in: $(echo $elsewhere)"; fi
done

# --- tagged claims (WIKI.md, *Tagging claims*) --------------------------------
# Prints one line per problem with the tags in <dir>: each is in one of the two
# forms WIKI.md gives, with a real date, and ends its claim, one to a line.
tag_problems() {
  python3 -I "$CHECK" --tags "$1"
  [ $? -le 1 ] || echo "the tag scan of $1 failed"
}

# --- learned claims (WIKI.md, *Older entries*) ----------------------------------
# Prints one line per problem with the learned claims in <dir>: each is one line
# of its own in exactly the form WIKI.md gives, naming its source and when the
# source said it, a settled one saying when and what the owner settled; none is there
# twice, linked or not; and none is in an atom, which can't carry the label.
learned_problems() {
  python3 -I "$CHECK" --learned "$1"
  [ $? -le 1 ] || echo "the learned-claims scan of $1 failed"
}

# --- every claim is dated (WIKI.md, *Dating claims*) ---------------------------
# Each section of prose (the intro and each '## ' section, except Source and
# Related) must carry an ISO date or an Unresolved mark. A section with no
# "As of" line of its own must also date each list item separately, so one
# dated bullet can't cover an undated one. An entry drawn from a single source
# may instead say so once, in its intro: "All claims as of YYYY-MM-DD ...
# unless dated otherwise."
undated_in() { python3 -I "$CHECK" --undated "$1"; [ $? -le 1 ]; }

# --- the real wiki ---------------------------------------------------------------
# Content is the rethread folder's, never the repository's, so with no <dir> given the
# real wiki is the one in the folder bin/brain where names. Where it names none (a
# clone with no rethread folder set, or the fresh clone GitHub's workflow runs in),
# skip to the checks that build their own. A rethread folder that has lost wiki/ is
# still the real brain, and still fails.
real_wiki=1
if [ -z "$WIKI" ]; then
  if brain="$("$REPO/bin/brain" where 2>/dev/null)"; then WIKI="$brain/wiki"
  else
    real_wiki=0
    printf 'skip %s\n' "real-wiki checks: bin/brain where names no rethread folder for this clone"
  fi
fi

if [ "$real_wiki" -eq 1 ]; then
problems="$(python3 -I "$CHECK" "$WIKI" 2>&1)"
scan=$?
if [ "$scan" -eq 0 ]; then pass "the wiki holds to WIKI.md (scripts/check-wiki)"
elif [ "$scan" -eq 1 ]; then fail "the wiki holds to WIKI.md (scripts/check-wiki)" "problems:
$(printf '%s\n' "$problems" | sed 's/^/       /')"
else fail "the wiki holds to WIKI.md (scripts/check-wiki)" "the check itself failed (exit $scan): $problems"; fi
fi  # real_wiki

# --- the tag check itself ---------------------------------------------------------
TAGS="$REPO/tests/fixtures/tags"
out="$(tag_problems "$TAGS/good"; undated_in "$TAGS/good")"
if [ -z "$out" ]; then pass "good tags pass"
else fail "good tags pass" "$out"; fi
for d in "$TAGS"/bad/*/; do
  [ -d "$d" ] || { fail "bad tag samples exist" "nothing in $TAGS/bad"; break; }
  name="$(basename "$d")"
  out="$(tag_problems "$d")"
  if [ -n "$out" ]; then pass "bad tag sample $name is caught"
  else fail "bad tag sample $name is caught" "the check found nothing"; fi
done
# The whole check runs the tag check too, so a bad tag fails a session's check.
S="$(mktemp -d)"
cp -R "$TAGS/bad/two-tags" "$S/wiki"
printf '# Wiki index\n\n- [A title](e.md) — a claim · updated 2026-12-12\n' > "$S/wiki/INDEX.md"
out="$(python3 -I "$CHECK" "$S/wiki" 2>&1)"
if grep -q 'more than one tag' <<<"$out"; then pass "check-wiki checks the tags"
else fail "check-wiki checks the tags" "$out"; fi
rm -rf "$S"

# --- the learned-claims check itself, and the list of what is unsettled ---------
FIX="$REPO/tests/fixtures/learned"
out="$(learned_problems "$FIX/good"; undated_in "$FIX/good")"
if [ -z "$out" ]; then pass "good learned claims pass"
else fail "good learned claims pass" "$out"; fi
for d in "$FIX"/bad/*/; do
  [ -d "$d" ] || { fail "bad learned samples exist" "nothing in $FIX/bad"; break; }
  name="$(basename "$d")"
  case "$name" in undated-*) out="$(undated_in "$d")" ;; *) out="$(learned_problems "$d")" ;; esac
  if [ -n "$out" ]; then pass "bad learned sample $name is caught"
  else fail "bad learned sample $name is caught" "the check found nothing"; fi
done
# The command WIKI.md gives is run as written, on a copy of the good sample.
list="$(grep -E '^grep .*not settled' "$DEF")"
S="$(mktemp -d)"
cp -R "$FIX/good" "$S/wiki"
out="$(cd "$S" && eval "$list")"
if [ "$(grep -c . <<<"$out")" = 2 ] && grep -q 'design-language.md.*screenshots' <<<"$out" \
   && grep -q 'pricing.md.*said 2026-10-30' <<<"$out" && ! grep -q 'Owner:' <<<"$out"; then
  pass "WIKI.md's command lists every unsettled learning, and only those"
else fail "WIKI.md's command lists every unsettled learning, and only those" "${list:-no such command in WIKI.md}:
$out"; fi
rm -rf "$S"

# --- publish doesn't list the index as an entry --------------------------------
# It renders the rethread folder it is given (#140), which holds no copy of bin/.
S="$(mktemp -d)"
mkdir -p "$S/wiki" "$S/projects" "$S/archive"
printf '# Some entry\n\nA claim, as of 2026-10-01.\n' > "$S/wiki/some-entry.md"
printf '# Wiki index\n\n- [Some entry](some-entry.md) — a claim · updated 2026-10-01\n' > "$S/wiki/INDEX.md"
python3 "$REPO/bin/publish.py" "$S" >/dev/null 2>&1
if [ -f "$S/site/wiki.html" ]; then pass "publish renders into the rethread folder it is given"
else fail "publish renders into the rethread folder it is given" "no $S/site"; fi
if grep -q "Some entry" "$S/site/wiki.html" 2>/dev/null; then pass "publish lists ordinary entries"
else fail "publish lists ordinary entries" "Some entry missing from wiki.html"; fi
if grep -q "Wiki index" "$S/site/wiki.html" 2>/dev/null; then
  fail "publish does not list the index as an entry" "Wiki index card found in wiki.html"
else pass "publish does not list the index as an entry"; fi
rm -rf "$S"
S="$(mktemp -d)"; mkdir -p "$S/wiki"
printf '# Some entry\n\nA claim, as of 2026-10-01.\n' > "$S/wiki/some-entry.md"
if python3 "$REPO/bin/publish.py" "$S" >/dev/null 2>&1 && [ -f "$S/site/index.html" ]; then pass "publish renders a rethread folder with no projects/ or archive/ yet"
else fail "publish renders a rethread folder with no projects/ or archive/ yet" "$(python3 "$REPO/bin/publish.py" "$S" 2>&1 | tail -2)"; fi
rm -rf "$S"

echo
[ "$fails" -eq 0 ] && { echo "all passed"; exit 0; } || { echo "$fails failed"; exit 1; }
