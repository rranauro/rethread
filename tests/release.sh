#!/usr/bin/env bash
# Checks the plugin's release (#136): a PR leaves the plugin's version alone, and
# bin/release, which the release workflow runs on main, sets the next minor
# version after a change to the plugin has merged, the same in plugin.json, every
# skill and scripts/VERSION. Run on a throwaway repository, never this one.
#
#   tests/release.sh
set -uo pipefail
# bin/release commits, and a CI runner has no git identity of its own.
export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t
# The names a release checks what ships for (bin/leaks.py, #161): no one's.
export BRAIN_NAMES=Examplia

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
RELEASE="$REPO/bin/release"
fails=0
pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n     %s\n' "$1" "$2"; fails=$((fails+1)); }
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT

R="$T/repo"; P="$R/plugins/rethread"
g() { git -C "$R" -c user.name=t -c user.email=t@t "$@"; }
mkdir -p "$P/.claude-plugin" "$P/skills/save" "$P/skills/close" "$P/scripts"
printf '{\n  "name": "second-brain",\n  "version": "1.4.0"\n}\n' > "$P/.claude-plugin/plugin.json"
for s in save close; do
  printf -- '---\nname: %s\n---\n\n# %s\n\nThis is version 1.4.0. It does things.\n' "$s" "$s" > "$P/skills/$s/SKILL.md"
done
printf '1.4.0\n' > "$P/scripts/VERSION"
printf 'notes\n' > "$R/README.md"
git init -q -b main "$R" && g add -A && g commit -qm start

# stamps: what bin/release --stamps lists, plugin.json's version first, on one line.
stamps() { (cd "$R" && "$RELEASE" --stamps 2>/dev/null) | cut -d' ' -f1 | xargs; }
commits() { g rev-list --count HEAD; }
# branch <name> <file> <text>: a branch off main that writes one file.
branch() { g checkout -q -b "$1" main && printf '%s\n' "$3" > "$R/$2" && g add -A && g commit -qm "$1" && g checkout -q main; }
merge() { g merge -q --no-ff -m "Merge $1" "$1"; }
release() { (cd "$R" && "$RELEASE" 2>&1); }

# --- nothing to release on a fresh start ------------------------------------------
before="$(commits)"; out="$(release)"
if [ "$(commits)" = "$before" ] && [ "$(stamps)" = "1.4.0 1.4.0 1.4.0 1.4.0" ]; then pass "with no change since the last version, it releases nothing"
else fail "with no change since the last version, it releases nothing" "$out / $(stamps)"; fi

# --- two PRs open at once, merged in turn ------------------------------------------
branch one plugins/rethread/skills/save/notes.md "one"
branch two plugins/rethread/scripts/filing "two"
merge one; out="$(release)"
first="$(stamps)"
if [ "$first" = "1.5.0 1.5.0 1.5.0 1.5.0" ]; then pass "the first merged change is released as the next minor, in every stamp"
else fail "the first merged change is released as the next minor, in every stamp" "$out / $first"; fi
case "$out" in *1.5.0*) pass "it says which version it released" ;; *) fail "it says which version it released" "$out" ;; esac
if [ "$(g log -1 --format=%s)" != "Merge one" ] && g diff --quiet HEAD -- && [ "$(g diff --name-only HEAD^ HEAD | sort | xargs)" = \
  "plugins/rethread/.claude-plugin/plugin.json plugins/rethread/scripts/VERSION plugins/rethread/skills/close/SKILL.md plugins/rethread/skills/save/SKILL.md" ]
then pass "the release is one commit that changes only the stamps"
else fail "the release is one commit that changes only the stamps" "$(g log -1 --format=%s): $(g diff --name-only HEAD^ HEAD | xargs)"; fi
merge two; out="$(release)"
if [ "$(stamps)" = "1.6.0 1.6.0 1.6.0 1.6.0" ]; then pass "the second, merged after it, gets a version no earlier release used"
else fail "the second, merged after it, gets a version no earlier release used" "$out / $(stamps)"; fi

# --- run again, or after a change outside the plugin: nothing --------------------
before="$(commits)"; out="$(release)"
if [ "$(commits)" = "$before" ]; then pass "run again with nothing to release, it does nothing"
else fail "run again with nothing to release, it does nothing" "$out"; fi
branch docs README.md "more notes"; merge docs
before="$(commits)"; out="$(release)"
if [ "$(commits)" = "$before" ] && [ "$(stamps)" = "1.6.0 1.6.0 1.6.0 1.6.0" ]; then pass "a change outside the plugin is not released"
else fail "a change outside the plugin is not released" "$out / $(stamps)"; fi

# --- a run that was missed is caught by the next ---------------------------------
branch three plugins/rethread/skills/close/notes.md "three"
branch four plugins/rethread/skills/save/notes.md "four"
merge three; merge four; out="$(release)"
if [ "$(stamps)" = "1.7.0 1.7.0 1.7.0 1.7.0" ]; then pass "two merges with one missed run between them are released together, newer than before"
else fail "two merges with one missed run between them are released together, newer than before" "$out / $(stamps)"; fi

# --- a skill added at an older version is stamped with the new one ---------------
g checkout -q -b five main~1
mkdir -p "$P/skills/discuss"; printf -- '---\nname: discuss\n---\n\nThis is version 1.6.0.\n' > "$P/skills/discuss/SKILL.md"
g add -A && g commit -qm five && g checkout -q main && merge five; out="$(release)"
if [ "$(stamps)" = "1.8.0 1.8.0 1.8.0 1.8.0 1.8.0" ]; then pass "a skill a PR added at an older version states the released one"
else fail "a skill a PR added at an older version states the released one" "$out / $(stamps)"; fi

# --- a version a skill cites in prose isn't a stamp -------------------------------
branch six plugins/rethread/skills/close/SKILL.md "$(printf -- '---\nname: close\n---\n\nThis is version 1.8.0. It needs Claude Code 2.1.0.')"
merge six; out="$(release)"
if [ "$(stamps)" = "1.9.0 1.9.0 1.9.0 1.9.0 1.9.0" ] && grep -qF "Claude Code 2.1.0" "$P/skills/close/SKILL.md"; then
  pass "a version a skill cites in prose is left alone, and doesn't stop the release"
else fail "a version a skill cites in prose is left alone, and doesn't stop the release" "$out / $(stamps)"; fi

# --- a plugin that names the developer's isn't released (#161) ---------------------
branch leak plugins/rethread/skills/save/notes.md "As Examplia said, in /Users/someone/x."; merge leak
before="$(commits)"; out="$(release)"
if [ "$(commits)" = "$before" ] && [ "$(stamps)" = "1.9.0 1.9.0 1.9.0 1.9.0 1.9.0" ] \
  && [[ "$out" == *"skills/save/notes.md:1"* ]] && [[ "$out" != *Examplia* ]]; then
  pass "a plugin that names the owner or a home folder isn't released, and the refusal says where, not what"
else fail "a plugin that names the owner or a home folder isn't released, and the refusal says where, not what" "$out / $(stamps)"; fi
printf 'As the owner said.\n' > "$P/skills/save/notes.md"; g commit -qam unleak
before="$(commits)"; out="$(BRAIN_NAMES= release)"
if [ "$(commits)" = "$before" ] && [[ "$out" == *"BRAIN_NAMES"* ]]; then pass "with no names to check for, nothing is released, and it says why"
else fail "with no names to check for, nothing is released, and it says why" "$out"; fi

# --- the release stages only the stamps, and only on main ---------------------------
branch seven plugins/rethread/skills/save/notes.md "seven"; merge seven
printf 'wip\n' > "$P/skills/save/draft.md"; out="$(release)"
if [ "$(stamps)" = "1.10.0 1.10.0 1.10.0 1.10.0 1.10.0" ] && [ -z "$(g ls-files -- "$P/skills/save/draft.md")" ]; then
  pass "the release commits only the stamps, not a file it didn't write"
else fail "the release commits only the stamps, not a file it didn't write" "$out / $(g ls-files -- "$P/skills/save/draft.md")"; fi
rm "$P/skills/save/draft.md"
g checkout -q -b eight main && printf 'eight\n' > "$P/skills/save/notes.md" && g add -A && g commit -qm eight
before="$(commits)"; out="$(release)"
if [ "$(commits)" = "$before" ] && case "$out" in *main*) true ;; *) false ;; esac; then pass "off main, it refuses to release, and says so"
else fail "off main, it refuses to release, and says so" "$out"; fi
g checkout -q main

# --- --stamps fails on one that disagrees -----------------------------------------
printf '1.2.3\n' > "$P/scripts/VERSION"
if out="$(cd "$R" && "$RELEASE" --stamps 2>&1)"; then fail "--stamps fails where a stamp isn't plugin.json's" "passed: $out"
else case "$out" in *"scripts/VERSION 1.2.3"*) pass "--stamps fails where a stamp isn't plugin.json's, and names it" ;;
  *) fail "--stamps fails where a stamp isn't plugin.json's, and names it" "$out" ;; esac; fi
g checkout -q -- "$P/scripts/VERSION"

# --- a PR that changes the version fails ------------------------------------------
# --check compares HEAD with its merge-base with the base it is given, as the
# tests do on a PR against origin/main.
check() { (cd "$R" && "$RELEASE" --check "$1" 2>&1); }
g checkout -q -b plain main && printf 'x\n' > "$P/skills/save/more.md" && g add -A && g commit -qm plain
if out="$(check main)"; then pass "a PR that changes the plugin and not its version passes"
else fail "a PR that changes the plugin and not its version passes" "$out"; fi
g checkout -q -b bumped main
sed -i.bak 's/1\.10\.0/1.11.0/' "$P/.claude-plugin/plugin.json" "$P/scripts/VERSION" "$P"/skills/*/SKILL.md && find "$P" -name '*.bak' -delete
g add -A && g commit -qm bumped
if out="$(check main)"; then fail "a PR that changes the plugin's version fails" "passed"
else case "$out" in *1.10.0*1.11.0*) pass "a PR that changes the plugin's version fails, and says from what to what" ;;
  *) fail "a PR that changes the plugin's version fails, and says from what to what" "$out" ;; esac; fi
# A branch cut before a release isn't changing the version: the release is main's.
g checkout -q -b behind main~2 && printf 'y\n' > "$P/skills/close/more.md" && g add -A && g commit -qm behind
if out="$(check main)"; then pass "a branch behind a release on main passes"
else fail "a branch behind a release on main passes" "$out"; fi
# A skill a PR adds at main's version stays valid after a release lands on main:
# the PR's checks run on the merge with main, and the next release restamps it.
g checkout -q -b nine main~2
mkdir -p "$P/skills/examine"; printf -- '---\nname: examine\n---\n\nThis is version %s.\n' "$(cd "$R" && "$RELEASE" --stamps | head -1 | cut -d' ' -f1)" > "$P/skills/examine/SKILL.md"
g add -A && g commit -qm nine && g checkout -q -b nine-merge main && g merge -q --no-ff -m "merge ref" nine
if out="$(check main)"; then pass "a skill a PR added passes on the merge with a newer main"
else fail "a skill a PR added passes on the merge with a newer main" "$out"; fi
# ...but an existing skill that disagrees still fails there.
sed -i.bak 's/This is version [0-9.]*\./This is version 0.0.1./' "$P/skills/save/SKILL.md" && rm "$P/skills/save/SKILL.md.bak"
if out="$(check main)"; then fail "on a PR, a skill main has that states another version fails" "passed"
else pass "on a PR, a skill main has that states another version fails"; fi
g checkout -q -- "$P/skills/save/SKILL.md"
# A skill with no stamp line can't be released.
printf -- '---\nname: save\n---\n\nNo version here.\n' > "$P/skills/save/SKILL.md"
if out="$(check main)"; then fail "a skill with no 'This is version' line fails" "passed"
else pass "a skill with no 'This is version' line fails"; fi
g checkout -q -- "$P/skills/save/SKILL.md"
g checkout -q main

# --- the plugin's folder moved (#6): its version history follows it ----------------
# Released under plugins/second-brain, then moved to plugins/rethread by a PR: the PR
# leaves the version alone, and the release after it is the next minor.
M="$T/moved"; g2() { git -C "$M" -c user.name=t -c user.email=t@t "$@"; }
O="$M/plugins/second-brain"; mkdir -p "$O/.claude-plugin" "$O/skills/save" "$O/scripts"
printf '{\n  "name": "second-brain",\n  "version": "2.3.0"\n}\n' > "$O/.claude-plugin/plugin.json"
printf -- '---\nname: save\n---\n\nThis is version 2.3.0.\n' > "$O/skills/save/SKILL.md"; printf '2.3.0\n' > "$O/scripts/VERSION"
git init -q -b main "$M" && g2 add -A && g2 commit -qm start
g2 checkout -q -b move && g2 mv plugins/second-brain plugins/rethread && g2 commit -qm move
if out="$(cd "$M" && "$RELEASE" --check main 2>&1)"; then pass "a PR that moves the plugin's folder leaves its version alone"
else fail "a PR that moves the plugin's folder leaves its version alone" "$out"; fi
g2 checkout -q main && g2 merge -q --no-ff -m "Merge move" move
out="$(cd "$M" && "$RELEASE" 2>&1)"
if [ "$(cd "$M" && "$RELEASE" --stamps 2>/dev/null | cut -d' ' -f1 | xargs)" = "2.4.0 2.4.0 2.4.0" ]; then pass "the move is released as the next minor"
else fail "the move is released as the next minor" "$out"; fi

# --- the workflow runs it on main, one at a time, and pushes as the deploy key -------
# The main ruleset refuses the built-in token's push and lets deploy keys bypass it
# (#155), so the checkout carries the key and the token only reads. The key is a
# secret of the versioning environment (#160; skills/README.md, The plugin).
WF="$REPO/.github/workflows/release.yml"
if [ -f "$WF" ]; then
  wf="$(cat "$WF")"
  for want in "branches: [main]" "contents: read" "ssh-key: \${{ secrets.RELEASE_DEPLOY_KEY }}" "cancel-in-progress: false" "fetch-depth: 0" "bin/release" "git push origin HEAD:main" "No RELEASE_DEPLOY_KEY secret" "environment: versioning"; do
    case "$wf" in *"$want"*) pass "the release workflow has: $want" ;; *) fail "the release workflow has: $want" "not in $WF" ;; esac
  done
  case "$wf" in *"contents: write"*) fail "the release workflow's token can't push" "contents: write in $WF" ;;
    *) pass "the release workflow's token can't push" ;; esac
else fail "a release workflow exists" "missing $WF"; fi
# ...and skills/README.md tells another install to keep the key there too.
if grep -qF 'deployment branches are `main` only' "$REPO/skills/README.md"; then
  pass "skills/README.md says to keep the key in a main-only versioning environment"
else fail "skills/README.md says to keep the key in a main-only versioning environment" "not in skills/README.md"; fi

# --- the tests hold this repository's PRs to it ------------------------------------
if grep -qF 'bin/release" --check' "$REPO/tests/save-skill.sh"; then pass "tests/save-skill.sh fails a PR that changes the version"
else fail "tests/save-skill.sh fails a PR that changes the version" "it doesn't run bin/release --check"; fi

echo
[ "$fails" -eq 0 ] && { echo "all passed"; exit 0; } || { echo "$fails failed"; exit 1; }
