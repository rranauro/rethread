#!/usr/bin/env bash
# Checks bin/brain setup (#93): it writes RETHREAD.md, the file that marks a folder
# as a rethread folder, only in a clone whose folder is named as
# plugins/rethread/hooks/brain-names lists, or that name followed by -<suffix>, wherever that folder is, spaces in
# its path included; it never overwrites one; git never tracks it; and it makes
# the stamped script copy (#121, #128). Then that the rethread plugin's setup
# skill sets up a folder with no clone (#128): it refuses what bin/brain setup
# does, all before any write, but needs no clone, and ends as bin/brain setup does.
# Guards: what an install receives and how the plugin is developed and released: the plugin's setup skill and bin/brain setup.
#
#   tests/setup.sh
set -uo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
fails=0
pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n     %s\n' "$1" "$2"; fails=$((fails+1)); }

T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
# A rethread folder to set up: what setup reads, in a repository of its own.
brain() { # brain <folder>
  mkdir -p "$1/bin" "$1/plugins/rethread/hooks"
  cp "$REPO/bin/brain" "$1/bin/"
  cp -R "$REPO/plugins/rethread/scripts" "$1/plugins/rethread/"
  cp "$REPO/plugins/rethread/hooks/brain-names" "$REPO/plugins/rethread/hooks/brain.py" "$1/plugins/rethread/hooks/"
  cp "$REPO/.gitignore" "$1/"
  git -C "$1" init -q
  git -C "$1" add -A
  git -C "$1" -c user.name=t -c user.email=t@example.com commit -qm x
}
setup() { (cd "$T" && "$1/bin/brain" setup) 2>&1; }

good="$T/My Mac Folder/rethread"
brain "$good"
out="$(setup "$good")"; code=$?
if [ "$code" -eq 0 ] && [ -f "$good/RETHREAD.md" ]; then pass "it marks a rethread folder whose path has spaces"
else fail "it marks a rethread folder whose path has spaces" "exit $code: $out"; fi
if grep -qF "bin/brain setup" "$good/RETHREAD.md" 2>/dev/null; then pass "the marker says what wrote it"
else fail "the marker says what wrote it" "$(cat "$good/RETHREAD.md" 2>&1)"; fi
case "$out" in *"house rules"*"rethread plugin"*) pass "it ends by saying to check the house rules, in the one plugin";; *) fail "it ends by saying to check the house rules, in the one plugin" "$out";; esac
stamp="$(cat "$REPO/plugins/rethread/scripts/VERSION")"
if [ "$(cat "$good/scripts/VERSION" 2>/dev/null)" = "$stamp" ] && cmp -s "$REPO/plugins/rethread/scripts/filing" "$good/scripts/filing"
then pass "it makes the script copy, stamped with the plugin's version"
else fail "it makes the script copy, stamped with the plugin's version" "$(ls "$good/scripts" 2>&1)"; fi
if [ -z "$(git -C "$good" status --porcelain -- RETHREAD.md)" ]; then pass "git ignores the marker"
else fail "git ignores the marker" "$(git -C "$good" status --porcelain)"; fi
# git tracks nothing under projects/ (#163), so setup makes Intake's folder, for
# README step 4 to put first in Context.
if [ -d "$good/projects/intake" ]; then pass "it makes Intake's folder, projects/intake"
else fail "it makes Intake's folder, projects/intake" "$(ls "$good/projects" 2>&1)"; fi

real="$(cd "$good" && pwd -P)"
if [ "$(cd "$T" && "$good/bin/brain" where 2>&1)" = "$real" ]; then pass "bin/brain where then names the folder it set up"
else fail "bin/brain where then names the folder it set up" "$(cd "$T" && "$good/bin/brain" where 2>&1)"; fi
git -C "$good" config brain.folder "$T/elsewhere-set"
setup "$good" >/dev/null
if [ "$(git -C "$good" config --get brain.folder)" = "$T/elsewhere-set" ]; then pass "run again, it leaves a rethread folder already set as it is"
else fail "run again, it leaves a rethread folder already set as it is" "$(git -C "$good" config --get brain.folder)"; fi
"$good/bin/brain" where "$real" >/dev/null 2>&1
echo "kept" >> "$good/RETHREAD.md"; before="$(cat "$good/RETHREAD.md")"
out="$(setup "$good")"; code=$?
if [ "$code" -eq 0 ] && [ "$(cat "$good/RETHREAD.md")" = "$before" ]; then pass "run again, it leaves the marker as it is"
else fail "run again, it leaves the marker as it is" "exit $code: $out"; fi

other="$T/elsewhere/brain"
brain "$other"
out="$(setup "$other")"; code=$?
if [ "$code" -ne 0 ] && [ ! -e "$other/RETHREAD.md" ] && [ ! -e "$other/scripts" ]; then pass "it refuses a folder named otherwise"
else fail "it refuses a folder named otherwise" "exit $code: $out"; fi
if [ ! -e "$other/raw" ]; then pass "a refused setup leaves no content folders behind"
else fail "a refused setup leaves no content folders behind" "$(ls "$other")"; fi
case "$out" in *second-brain*) pass "and says what the folder may be named";; *) fail "and says what the folder may be named" "$out";; esac

wt="$T/worktrees/second-brain"
git -C "$good" worktree add -q "$wt" 2>/dev/null
out="$(setup "$wt")"; code=$?
if [ "$code" -ne 0 ] && [ ! -e "$wt/RETHREAD.md" ]; then pass "it refuses a worktree"
else fail "it refuses a worktree" "exit $code: $out"; fi

# The house rules take the outermost rethread folder for the root, so a rethread folder
# inside another would have its raw/ unguarded.
nested="$T/second-brain/old/second-brain"
brain "$nested"
out="$(setup "$nested")"; code=$?
if [ "$code" -ne 0 ] && [ ! -e "$nested/RETHREAD.md" ] && [ ! -e "$nested/scripts" ]; then pass "it refuses a clone inside another rethread folder"
else fail "it refuses a clone inside another rethread folder" "exit $code: $out"; fi

copy="$T/copy/second-brain"
mkdir -p "$copy"; cp -R "$good/bin" "$good/plugins" "$copy/"
out="$(setup "$copy")"; code=$?
if [ "$code" -ne 0 ] && [ ! -e "$copy/RETHREAD.md" ]; then pass "it refuses a folder that isn't a clone"
else fail "it refuses a folder that isn't a clone" "exit $code: $out"; fi

# A rethread folder may be named second-brain-<suffix> too (#126).
suffixed="$T/Studio/second-brain-studio"
brain "$suffixed"
out="$(setup "$suffixed")"; code=$?
if [ "$code" -eq 0 ] && [ -f "$suffixed/RETHREAD.md" ]; then pass "it marks a second-brain-<suffix> folder"
else fail "it marks a second-brain-<suffix> folder" "exit $code: $out"; fi
case "$(setup "$other")" in *"second-brain-<suffix>"*) pass "a refused name is told the pattern";; *) fail "a refused name is told the pattern" "$(setup "$other")";; esac
for name in second-brain- second-brainy my-second-brain; do
  brain "$T/names/$name"
  out="$(setup "$T/names/$name")"; code=$?
  if [ "$code" -ne 0 ] && [ ! -e "$T/names/$name/RETHREAD.md" ]; then pass "it refuses a folder named $name"
  else fail "it refuses a folder named $name" "exit $code: $out"; fi
done
nested="$T/second-brain-work/old/second-brain"
brain "$nested"
out="$(setup "$nested")"; code=$?
if [ "$code" -ne 0 ] && [ ! -e "$nested/RETHREAD.md" ]; then pass "it refuses a clone inside a second-brain-<suffix> folder"
else fail "it refuses a clone inside a second-brain-<suffix> folder" "exit $code: $out"; fi

# A folder of the pattern that already holds someone's files, and no marker,
# is never taken over (#126). Its own content is gitignored, so a folder from
# before the marker is still set up.
occupied="$T/Notes/rethread"
brain "$occupied"; mkdir -p "$T/Notes/rethread-2"
echo "my note" > "$occupied/a note.md"
for i in $(seq 1 3000); do echo x > "$occupied/n$i.md"; done  # more than a pipe holds
out="$(setup "$occupied")"; code=$?
if [ "$code" -ne 0 ] && [ ! -e "$occupied/RETHREAD.md" ] && [ ! -e "$occupied/scripts" ]; then pass "it refuses a folder that already holds someone's files"
else fail "it refuses a folder that already holds someone's files" "exit $code: $out"; fi
case "$out" in *rethread-3*) pass "and offers a free name in the pattern";; *) fail "and offers a free name in the pattern" "$out";; esac
case "$out" in *"house rules"*refuse*renamed*) pass "and says the house rules refuse Cowork there until it is renamed";; *) fail "and says the house rules refuse Cowork there until it is renamed" "$out";; esac
kept="$T/Old/second-brain"
brain "$kept"; mkdir -p "$kept/raw" "$kept/wiki" "$kept/projects/acme" "$kept/.claude/worktrees/x"
echo x > "$kept/raw/a.md"; echo x > "$kept/OWNER.md"; echo x > "$kept/projects/acme/state.md"
echo x > "$kept/CLAUDE.local.md"; echo x > "$kept/.claude/observations.jsonl"; echo x > "$kept/.claude/worktrees/x/a"
out="$(setup "$kept")"; code=$?
if [ "$code" -eq 0 ] && [ -f "$kept/RETHREAD.md" ]; then pass "it marks a rethread folder from before BRAIN.md, content and all"
else fail "it marks a rethread folder from before BRAIN.md, content and all" "exit $code: $out"; fi
echo "my note" > "$suffixed/a note.md"
out="$(setup "$suffixed")"; code=$?
if [ "$code" -eq 0 ]; then pass "a folder already set up is never refused for its files"
else fail "a folder already set up is never refused for its files" "exit $code: $out"; fi

# A folder set up before the rename holds BRAIN.md: it is still a rethread folder,
# and setup never adds a second marker to it (#6).
older="$T/Older/second-brain"
brain "$older"; echo "# This folder is a rethread folder" > "$older/BRAIN.md"
out="$(setup "$older")"; code=$?
if [ "$code" -eq 0 ] && [ ! -e "$older/RETHREAD.md" ] && [ -f "$older/scripts/VERSION" ]; then pass "a folder holding BRAIN.md is set up, with no second marker"
else fail "a folder holding BRAIN.md is set up, with no second marker" "exit $code: $out; $(ls "$older")"; fi
case "$out" in *"already set up"*BRAIN.md*) pass "and it says the folder was already set up, by its BRAIN.md";; *) fail "and it says the folder was already set up, by its BRAIN.md" "$out";; esac

# Renamed within the pattern, it is still a rethread folder, and still guarded.
mv "$suffixed" "$T/Studio/second-brain-work"
out="$(setup "$T/Studio/second-brain-work")"; code=$?
if [ "$code" -eq 0 ] && [ -f "$T/Studio/second-brain-work/RETHREAD.md" ]; then pass "renamed within the pattern, it is still set up"
else fail "renamed within the pattern, it is still set up" "exit $code: $out"; fi

# --- the plugin's setup skill: no clone needed (#128) ------------------------------
SKILL="$REPO/plugins/rethread/skills/setup/SKILL.md"
if [ -f "$SKILL" ]; then pass "the plugin carries a setup skill"
else fail "the plugin carries a setup skill" "no $SKILL"; fi
skill="$(cat "$SKILL" 2>/dev/null)"
says() { # says <label> <text> <fixed string>
  case "$2" in *"$3"*) pass "$1";; *) fail "$1" "doesn't say: $3";; esac
}
says "it reads the pattern from the plugin's list" "$skill" "hooks/brain-names"
says "it checks everything before it writes anything" "$skill" "before it writes anything"
says "it refuses a name outside the pattern" "$skill" "is named outside the pattern"
says "it refuses a rethread folder inside another" "$skill" "inside another"
says "it refuses an occupied folder, as bin/brain setup does" "$skill" "won't take it over"
says "run again, it leaves a set-up folder as it is" "$skill" "leave it as it is"
says "it never overwrites a marker" "$skill" "set -o noclobber"
says "it writes RETHREAD.md by the folder's full path" "$skill" "cat > <folder>/RETHREAD.md"
says "a folder holding BRAIN.md is already set up" "$skill" "holds \`RETHREAD.md\` or \`BRAIN.md\`"
says "it never writes a second marker" "$skill" "never writes a second marker"
case "$skill" in *lesson*) fail "it reads nothing before it runs to override it (#53)" "it still names lessons";;
  *) pass "it reads nothing before it runs to override it (#53)";; esac
says "a failed script copy stops setup" "$skill" "stop: setup isn't done"
says "it makes the stamped script copy, as AGENTS.md Scripts says" "$skill" "\`AGENTS.md\` *Scripts*"
says "it tells the owner to make projects on the desktop" "$skill" "Make your rethread folder's projects on the desktop"
says "it tells them what the plugin's README says of the phone" "$skill" "\`plugins/rethread/README.md\` *Setting it up*, step 4"
# What a phone session does in a desktop-made project, as probed (#147): no folder at first, then it asks.
preadme="$(cat "$REPO/plugins/rethread/README.md")"
says "the plugin's README: a project made on the phone never has the folder" "$preadme" "A project made on the phone never has your rethread folder"
says "the plugin's README says when the phone's behaviour was checked" "$preadme" "checked on the phone on 2026-11-28"
says "a phone session starts with no folder connected" "$preadme" "starts with no folder connected"
says "the phone session asks for access to the rethread folder" "$preadme" "asks for access to your rethread folder"
says "it reaches the folder once the owner approves on the phone" "$preadme" "once you approve on the phone"
says "a new phone session asks again after the owner declines" "$preadme" "a new session asks again"
case "$skill" in *"opened later on the phone, reads its folder"*) fail "it no longer promises the phone reads the folder unasked" "still says: opened later on the phone, reads its folder";; *) pass "it no longer promises the phone reads the folder unasked";; esac
says "it ends with the guard check, naming one plugin" "$skill" "naming the \`rethread\` plugin alone"
says "it needs only the plugin" "$skill" "It needs only this plugin"
says "it offers to walk the owner through making the first project" "$skill" "walk you through making your first project"
# RETHREAD.md is the same file whichever setup wrote it: its sentence about keeping it there.
keep="A session takes the folder that holds this file for your rethread folder"
says "bin/brain setup's RETHREAD.md says what it is for" "$(cat "$good/RETHREAD.md")" "$keep"
says "the skill's RETHREAD.md says the same" "$skill" "$keep"

[ "$fails" -eq 0 ] || { printf '\n%d failed\n' "$fails"; exit 1; }
printf '\nall passed\n'
