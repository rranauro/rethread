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
says "what Rethread is" "start from what you've already worked out"
says "to install it by uploading the zip" "Upload plugin"
says "not to unzip it before uploading" "Don't unzip"
says "to make an empty folder named rethread in Finder" 'empty folder named `rethread` in Finder'
says "to ask a Cowork session with access to it to set it up" "set up my rethread folder"
says "how to tell which version is installed" "which version of rethread"
says "where the newest version is" "Releases page"
says "how a newer version is installed" "upload it the same way"
says "what to do if Claude then shows two, or refuses it" "remove the installed one"
says "an account with the old house-rules plugin uninstalls it" 'old `house-rules` plugin, uninstall it'
says "the folder must hold nothing" "It must hold nothing"
says "a folder already set up is never set up again" "never set up again"
says "to make Intake's project" "Make Intake's project"
says "the recipe has the app's screens" '`rules/prompts/adding-a-project.md` beside this file'
says "to make projects on the desktop, never the phone" "A project made on the phone never has your rethread folder"
says "when the phone's behaviour was checked" "checked on the phone on 2026-11-28"
says "a phone session starts with no folder connected" "starts with no folder connected"
says "the phone session asks for access to the rethread folder" "asks for access to your rethread folder"
says "it reaches the folder once the owner approves on the phone" "once you approve on the phone"
says "a new phone session asks again after the owner declines" "a new session asks again"
says "the guard check" "touch -c wiki/house-rules-check.md"
says "setting up isn't done until the check is refused" "Setting up isn't done until it is refused"
says "a failed check goes to the hooks README" '`hooks/README.md` *Installing them*'

# --- it is the one account of setting up (#66) --------------------------------------
# The shared README points to it, rather than numbering the steps again.
shared="$(awk '$0=="## Setting up"{on=1;next} on&&/^## /{exit} on' "$REPO/$P/rules/README.md")"
if grep -qE '^[0-9]+\. ' <<<"$shared"; then
  fail "the shared README's Setting up numbers no steps of its own" "$(grep -E '^[0-9]+\. ' <<<"$shared" | cut -c1-80)"
else pass "the shared README's Setting up numbers no steps of its own"; fi
case "$shared" in *'`plugins/rethread/README.md` *Setting it up*'*) pass "the shared README's Setting up points here";;
  *) fail "the shared README's Setting up points here" "no \`plugins/rethread/README.md\` *Setting it up* in $P/rules/README.md";; esac
# Each workaround for how the app behaves is stated in one file, the one named.
once() { # once <label> <file> <fixed string>
  local found; found="$(git -C "$REPO" grep -lF -- "$3" -- plugins .claude-plugin 2>/dev/null)"
  if [ "$found" = "$2" ]; then pass "$1 is stated once, in $2"
  else fail "$1 is stated once, in $2" "found in: $(tr '\n' ' ' <<<"$found")"; fi
}
once "Safari's unzipping" "$P/README.md" "Open 'safe' files after downloading"
once "a project made on the phone" "$P/README.md" "A project made on the phone never has your rethread folder"
once "the Context panel not reordering" "$P/rules/prompts/adding-a-project.md" "doesn't reorder by dragging"
once "one memory switch for the whole app" "$P/rules/prompts/adding-a-project.md" "in the **Cowork** panel"

# --- it names no version, so no release rewrites it ---------------------------------
if grep -qE '\b[0-9]+\.[0-9]+\.[0-9]+\b' "$README" 2>/dev/null; then
  fail "it names no version number, so a release leaves it alone" "$(grep -nE '\b[0-9]+\.[0-9]+\.[0-9]+\b' "$README")"
else pass "it names no version number, so a release leaves it alone"; fi

# --- it changes nothing a session loads --------------------------------------------
loose="$(git -C "$REPO" ls-files -- "$P" | awk -F/ 'NF==3 && $3!="LICENSE" {print $3}')"
if [ "$loose" = "README.md" ]; then
  pass "the README is the one file at the plugin's top beside its LICENSE, so it changes nothing Claude loads"
else fail "the README is the one file at the plugin's top beside its LICENSE, so it changes nothing Claude loads" "files there: $(tr '\n' ' ' <<<"$loose")"; fi
if ! cmp -s "$README" "$REPO/$P/rules/README.md"; then
  pass "it is apart from the shared rules' README, which sessions still read from rules/"
else fail "it is apart from the shared rules' README, which sessions still read from rules/" "the two are the same"; fi

echo
[ "$fails" -eq 0 ] && { echo "all passed"; exit 0; } || { echo "$fails failed"; exit 1; }
