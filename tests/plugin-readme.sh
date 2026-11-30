#!/usr/bin/env bash
# Checks the README at the top of the rethread plugin's folder (#25): the one an
# owner who has nothing but the plugin's release zip opens to learn what Rethread
# is, how to set it up and how to update it. Every zip carries it, since a zip is
# the plugin's folder as git tracks it (bin/release --zips). It names no version,
# so a release never rewrites it, and it adds nothing a session loads: the shared
# rules are still read from rules/ (tests/plugin-rules.sh). tests/what-ships.sh
# checks it names no owner, project or home folder, as it checks every file there.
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
says "how to tell which version is installed" "which version of the save skill"
says "where the newest version is" "Releases page"
says "how a newer version is installed" "upload the newer zip"
says "what to do if Claude then shows two, or refuses it" "remove the installed one"
says "where the fuller instructions are" '`README.md` *Setting up*'

# --- it names no version, so no release rewrites it ---------------------------------
if grep -qE '\b[0-9]+\.[0-9]+\.[0-9]+\b' "$README" 2>/dev/null; then
  fail "it names no version number, so a release leaves it alone" "$(grep -nE '\b[0-9]+\.[0-9]+\.[0-9]+\b' "$README")"
else pass "it names no version number, so a release leaves it alone"; fi

# --- it changes nothing a session loads --------------------------------------------
top="$(git -C "$REPO" ls-files -- "$P" | cut -d/ -f3 | LC_ALL=C sort -u | tr '\n' ' ')"
if [ "$top" = ".claude-plugin README.md hooks rules scripts skills " ]; then
  pass "the plugin's top holds the README beside what it held, and nothing Claude loads besides"
else fail "the plugin's top holds the README beside what it held, and nothing Claude loads besides" "it holds: $top"; fi
if cmp -s "$REPO/README.md" "$REPO/$P/rules/README.md" && ! cmp -s "$README" "$REPO/$P/rules/README.md"; then
  pass "the shared rules' README is still read from rules/, apart from the owner's"
else fail "the shared rules' README is still read from rules/, apart from the owner's" "rules/README.md isn't the master's copy, or the top README is it"; fi

echo
[ "$fails" -eq 0 ] && { echo "all passed"; exit 0; } || { echo "$fails failed"; exit 1; }
