#!/usr/bin/env bash
# Checks the README at the top of the rethread plugin's folder, the owner's (#25;
# DEVELOPING.md *The plugin*, *Its own README*). tests/what-ships.sh checks it
# names no owner, project or home folder, as it checks every file there.
# Guards: what an install receives: the rethread plugin's own README.
#
#   tests/plugin-readme.sh
set -uo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
P=plugins/rethread
README="$REPO/$P/README.md"
fails=0
pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n     %s\n' "$1" "$2"; fails=$((fails+1)); }
says() { # says <label> <fixed string>
  if grep -qiF -- "$2" "$README" 2>/dev/null; then pass "it says $1"; else fail "it says $1" "not in $P/README.md: $2"; fi
}

# --- it is there, and every zip carries it ----------------------------------------
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE
if [ -n "$(git -C "$REPO" ls-files -- "$P/README.md")" ]; then
  pass "the plugin's folder has a README at its top, which git tracks, so every zip carries it"
else fail "the plugin's folder has a README at its top, which git tracks, so every zip carries it" "no $P/README.md"; fi

# --- what an owner with only the zip needs ----------------------------------------
says "what Rethread is" "second brain"
says "to install it by uploading the zip" "Upload plugin"
says "not to unzip it before uploading" "Don't unzip"
says "to make an empty folder named rethread in Finder" 'empty folder named `rethread` in Finder'
says "to ask a Cowork session with access to it to set it up" "set up my rethread folder"
says "how to tell which version is installed" "which version of rethread"
says "where the newest version is" "Releases page"
says "how a newer version is installed" "upload it the same way"
says "what to do if Claude then shows two, or refuses it" "remove the installed one"
says "where the fuller instructions are" '`rules/README.md` beside this file, *Setting up*'

# --- it names no version, so no release rewrites it ---------------------------------
if grep -qE '\b[0-9]+\.[0-9]+\.[0-9]+\b' "$README" 2>/dev/null; then
  fail "it names no version number, so a release leaves it alone" "$(grep -nE '\b[0-9]+\.[0-9]+\.[0-9]+\b' "$README")"
else pass "it names no version number, so a release leaves it alone"; fi

# --- it changes nothing a session loads --------------------------------------------
loose="$(git -C "$REPO" ls-files -- "$P" | awk -F/ 'NF==3 {print $3}')"
if [ "$loose" = "README.md" ]; then
  pass "the README is the one file at the plugin's top, so it changes nothing Claude loads"
else fail "the README is the one file at the plugin's top, so it changes nothing Claude loads" "files there: $(tr '\n' ' ' <<<"$loose")"; fi
if ! cmp -s "$README" "$REPO/$P/rules/README.md"; then
  pass "it is apart from the shared rules' README, which sessions still read from rules/"
else fail "it is apart from the shared rules' README, which sessions still read from rules/" "the two are the same"; fi

echo
[ "$fails" -eq 0 ] && { echo "all passed"; exit 0; } || { echo "$fails failed"; exit 1; }
