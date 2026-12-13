#!/usr/bin/env bash
# Checks that "raw/ holds sources." holds: the rule is stated where every
# Cowork project reads it, the converse skill has a template for every source kind,
# a saved source can be found and read, and capture files in raw/ carry the
# header the skill asks for.
# Guards: what an install receives: the converse skill's capture rules and the plugin's check-captures script.
#
#   tests/capture.sh            check the repo, and raw/ where the checkout has one
#
# A folder's capture files are checked by the plugin's scripts/check-captures <dir>.
set -uo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
FIX="$REPO/tests/fixtures/capture"
SAVE=plugins/rethread/skills/converse/SKILL.md  # the capture rules, carried by the converse skill (#61, #55)
# The capture rules themselves, in the rethread plugin's scripts/: its house rules check a
# capture with them as a session saves it (#1), and a session runs check-captures from
# the rethread folder's copy where they couldn't (#14).
SCRIPTS="$REPO/plugins/rethread/scripts"
CHECK="$SCRIPTS/check-captures"
# Every kind of source, as kind:prefix:keys.
SOURCE_KINDS="$(python3 -I -B -c 'import sys; sys.path.insert(0, sys.argv[1]); import capture
for kind, (prefix, keys) in capture.SOURCE_KINDS.items(): print("%s:%s:%s" % (kind, prefix, ",".join(keys)))' "$SCRIPTS")"
fails=0
pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n     %s\n' "$1" "$2"; fails=$((fails+1)); }
has() { # has <file> <label> <fixed string>
  if grep -qF -- "$3" "$REPO/$1"; then pass "$2"; else fail "$2" "not in $1: $3"; fi
}

# Prints one line per problem in the capture files found directly in <dir>. A
# scan that fails prints a problem line too, and a crash its traceback (exit 1,
# as for problems found), so neither can read as a pass.
check_dir() {
  python3 -I "$CHECK" "$1" 2>&1
  local status=$?
  [ "$status" -le 1 ] || echo "scan of $1 failed (exit $status)"
}

# --- the rule is stated, in the settled words ----------------------------------
agents="$(<"$REPO/plugins/rethread/rules/AGENTS.md")"
if [[ "$agents" == *"raw/ holds sources."* ]]; then pass "AGENTS.md states the rule"
else fail "AGENTS.md states the rule" "settled wording not found"; fi

# --- each kind of source has a template ----------------------------------------
# One pass over the skill's templates: each source: key, and whether its
# template has a why line.
templates="$(awk '/^```markdown$/{on=1;k="";w=0;next} on&&/^```$/{if(k!="")print k, w;on=0;next} on&&/^source: /{k=$2} on&&/^why: "/{w=1}' "$REPO/$SAVE")"
for spec in $SOURCE_KINDS; do
  kind="${spec%%:*}"
  if grep -qx "$kind 1" <<<"$templates"; then pass "capture has a $kind template with a why line"
  else fail "capture has a $kind template with a why line" "no such template in the converse skill"; fi
done

# --- a saved source keeps its content (#60) ------------------------------------
# Capture fetches a link, and its template records how the content was got.
page="$(awk '/^### A web page or link/{on=1;next} on&&/^### /{exit} on' "$REPO/$SAVE")"
for line in '^content: ' '^fetched: ' '^said: '; do
  if grep -q "$line" <<<"$page"; then pass "capture's web-page template has ${line#^}"
  else fail "capture's web-page template has ${line#^}" "not under '### A web page or link'"; fi
done
if grep -qF "fetch it now" <<<"$page"; then pass "capture fetches a saved link"
else fail "capture fetches a saved link" "not under '### A web page or link'"; fi
for term in "content: none" "Content not kept: " "completes:"; do
  has "$SAVE" "capture says when to write $term" "$term"
done
for term in "content: none" "completes:"; do
  has plugins/rethread/rules/SOURCES.md "finding a saved source reads $term" "$term"
done

# A file that completes an archived source is well-formed, whether the archive
# kept its name (some older ones have no index row) or scripts/archive-file renamed it.
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP/raw" "$TMP/archive"; bash "$REPO/plugins/rethread/scripts/copy-scripts" "$TMP" >/dev/null
late=link-a-paywalled-page-2026-11-26.md; first=link-a-paywalled-page-2026-11-25.md
cp "$FIX/good/$late" "$TMP/raw/"
cp "$FIX/good/$first" "$TMP/archive/"
out="$(check_dir "$TMP/raw")"
if [ -z "$out" ]; then pass "a file may complete an archived source"
else fail "a file may complete an archived source" "$out"; fi
cp "$FIX/good/$first" "$TMP/raw/" && bash "$TMP/scripts/archive-file" "$TMP/raw/$first" >/dev/null
rm "$TMP/archive/$first"
out="$(check_dir "$TMP/raw")"
if [ -z "$out" ]; then pass "a file may complete a source archived under another name"
else fail "a file may complete a source archived under another name" "$out"; fi

# --- a saved source can be found, distilled or not (#60) -------------------------
# Runs the searches SOURCES.md gives, as written but for the placeholders.
searches="$(awk '/^## Finding a saved source/{on=1;next} on&&/^## /{exit} on&&/^```sh$/{c=1;next} on&&/^```$/{c=0} on&&c' "$REPO/plugins/rethread/rules/SOURCES.md" 2>/dev/null)"
map="$(grep -F '(title|why' <<<"$searches")"; words="$(grep -F '<words>' <<<"$searches")"; rest="$(grep -F '<saved file>' <<<"$searches")"
found() { (cd "$TMP" && bash -c "$1" 2>/dev/null); }
rm -rf "$TMP/raw" "$TMP/archive"; mkdir -p "$TMP/raw" "$TMP/archive"
cp "$FIX"/good/*.md "$TMP/raw/"; mv "$TMP/raw/$first" "$TMP/raw/yt-three-ways-to-use-grilling-2026-11-01.md" "$TMP/archive/"
out="$(found "$map")"
for f in raw/link-a-page-kept-as-it-read-2026-11-25.md "archive/$first" raw/yt-a-video-saved-without-a-reason-2026-11-01.md raw/file-a-statement-2026-11-03.md; do
  if grep -qF "$f:" <<<"$out"; then pass "the map lists $f"; else fail "the map lists $f" "not found"; fi
done
if grep -qF note- <<<"$out"; then fail "the map lists no conclusion" "$out"; else pass "the map lists no conclusion"; fi
if grep -qF /learning- <<<"$out"; then fail "the map lists no learning" "$out"; else pass "the map lists no learning"; fi
out="$(found "${words//<words>/subscription level}")"
if [ "$out" = raw/link-a-page-kept-as-it-read-2026-11-25.md ]; then pass "a source is found by its content alone"
else fail "a source is found by its content alone" "got: $out"; fi
out="$(found "${words//<words>/written design language}")"
if [ -z "$out" ]; then pass "a learning is not found as a source"
else fail "a learning is not found as a source" "got: $out"; fi
out="$(found "${rest//<saved file>/$first}")"
if [ "$out" = "raw/$late" ]; then pass "content supplied later is found from the source it completes"
else fail "content supplied later is found from the source it completes" "got: $out"; fi

# --- a decision is listed once (#30) ---------------------------------------------
# A session may already have written the decision into the README as it was
# settled, so a README change at close merges rather than adds a second.
readme="$(awk '$0=="### A project"{on=1;next} on&&/^##+ /{exit} on' "$REPO/$SAVE")"
for phrase in "already in the list" "merge into that item" "one more item at the top"; do
  if [[ "$readme" == *"$phrase"* ]]; then pass "a README change says: $phrase"
  else fail "a README change says: $phrase" "not under ### A project in the converse skill"; fi
done
close="$(sed -n '/^## What isn.t on it/,/^## /p' "$REPO/plugins/rethread/skills/close/SKILL.md")"
if [[ "$close" == *"never write it there twice"* ]]; then pass "close never writes a decision into Decisions twice"
else fail "close never writes a decision into Decisions twice" "not under ## What isn't on it in the close skill"; fi

# --- what is taken from a source is kept only on the owner's yes (#59) ---------------
learned="$(sed -n '/^## What the owner settles or takes from a source/,/^## /p' "$REPO/$SAVE")"
for phrase in "writing it on their yes" "when its source said it" "with no source there is none"; do
  if [[ "$learned" == *"$phrase"* ]]; then pass "capture's learning rule says: $phrase"
  else fail "capture's learning rule says: $phrase" "not under ## What the owner settles or takes from a source in the converse skill"; fi
done
if sed -n '/^### A dropped file/,/^## /p' "$REPO/$SAVE" | grep -qF '`learning-`'; then
  pass "a dropped file can't take the learning- prefix"
else fail "a dropped file can't take the learning- prefix" "not under ### A dropped file"; fi

# --- nothing mentions raw/hold (#35) -----------------------------------------
# raw/hold was an abandoned way to keep items out of the rethread folder; nothing creates
# it, so nothing that ships may send a session looking for it.
held="$(git -C "$REPO" grep -nF 'raw/hold' -- plugins .claude-plugin)"
if [ -z "$held" ]; then pass "nothing that ships mentions raw/hold"
else fail "nothing that ships mentions raw/hold" "$held"; fi

# --- the format check itself ----------------------------------------------------
out="$(check_dir "$FIX/good")"
if [ -z "$out" ]; then pass "good samples pass the format check"
else fail "good samples pass the format check" "$out"; fi
# Problem lines start with the file's name, so each bad sample is matched to its own.
bad="$(check_dir "$FIX/bad")"
for f in "$FIX"/bad/*.md; do
  if grep -qF "$(basename "$f"):" <<<"$bad"; then pass "bad sample $(basename "$f") is caught"
  else fail "bad sample $(basename "$f") is caught" "format check found nothing"; fi
done

# A checkout holds no content, so a raw/ that isn't there has nothing to check.
if [ -d "$REPO/raw" ]; then
  out="$(check_dir "$REPO/raw")"
  if [ -z "$out" ]; then pass "capture files in raw/ are well-formed"
  else fail "capture files in raw/ are well-formed" "$out"; fi
fi

echo
[ "$fails" -eq 0 ] && { echo "all passed"; exit 0; } || { echo "$fails failed"; exit 1; }
