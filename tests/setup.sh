#!/usr/bin/env bash
# Checks bin/brain setup (#93): it writes BRAIN.md, the file that marks a folder
# as a brain, only in a clone whose folder is named as
# plugins/second-brain/hooks/brain-names lists, or that name followed by -<suffix>, wherever that folder is, spaces in
# its path included; it never overwrites one; git never tracks it; and it makes
# the stamped script copy (#121, #128). Then that the second-brain plugin's setup
# skill sets up a folder with no clone (#128): it refuses what bin/brain setup
# does, all before any write, but needs no clone, and ends as bin/brain setup does.
#
#   tests/setup.sh
set -uo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
fails=0
pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n     %s\n' "$1" "$2"; fails=$((fails+1)); }

T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
# A brain to set up: what setup reads, in a repository of its own.
brain() { # brain <folder>
  mkdir -p "$1/bin" "$1/plugins/second-brain/hooks"
  cp "$REPO/bin/brain" "$1/bin/"
  cp -R "$REPO/plugins/second-brain/scripts" "$1/plugins/second-brain/"
  cp "$REPO/plugins/second-brain/hooks/brain-names" "$REPO/plugins/second-brain/hooks/brain.py" "$1/plugins/second-brain/hooks/"
  cp "$REPO/.gitignore" "$1/"
  git -C "$1" init -q
  git -C "$1" add -A
  git -C "$1" -c user.name=t -c user.email=t@example.com commit -qm x
}
setup() { (cd "$T" && "$1/bin/brain" setup) 2>&1; }

good="$T/My Mac Folder/second-brain"
brain "$good"
out="$(setup "$good")"; code=$?
if [ "$code" -eq 0 ] && [ -f "$good/BRAIN.md" ]; then pass "it marks a second-brain folder whose path has spaces"
else fail "it marks a second-brain folder whose path has spaces" "exit $code: $out"; fi
if grep -qF "bin/brain setup" "$good/BRAIN.md" 2>/dev/null; then pass "the marker says what wrote it"
else fail "the marker says what wrote it" "$(cat "$good/BRAIN.md" 2>&1)"; fi
case "$out" in *"house rules"*"second-brain plugin"*) pass "it ends by saying to check the house rules, in the one plugin";; *) fail "it ends by saying to check the house rules, in the one plugin" "$out";; esac
stamp="$(cat "$REPO/plugins/second-brain/scripts/VERSION")"
if [ "$(cat "$good/scripts/VERSION" 2>/dev/null)" = "$stamp" ] && cmp -s "$REPO/plugins/second-brain/scripts/filing" "$good/scripts/filing"
then pass "it makes the script copy, stamped with the plugin's version"
else fail "it makes the script copy, stamped with the plugin's version" "$(ls "$good/scripts" 2>&1)"; fi
if [ -z "$(git -C "$good" status --porcelain -- BRAIN.md)" ]; then pass "git ignores the marker"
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
if [ "$(git -C "$good" config --get brain.folder)" = "$T/elsewhere-set" ]; then pass "run again, it leaves a brain folder already set as it is"
else fail "run again, it leaves a brain folder already set as it is" "$(git -C "$good" config --get brain.folder)"; fi
"$good/bin/brain" where "$real" >/dev/null 2>&1
echo "kept" >> "$good/BRAIN.md"; before="$(cat "$good/BRAIN.md")"
out="$(setup "$good")"; code=$?
if [ "$code" -eq 0 ] && [ "$(cat "$good/BRAIN.md")" = "$before" ]; then pass "run again, it leaves the marker as it is"
else fail "run again, it leaves the marker as it is" "exit $code: $out"; fi

other="$T/elsewhere/brain"
brain "$other"
out="$(setup "$other")"; code=$?
if [ "$code" -ne 0 ] && [ ! -e "$other/BRAIN.md" ] && [ ! -e "$other/scripts" ]; then pass "it refuses a folder named otherwise"
else fail "it refuses a folder named otherwise" "exit $code: $out"; fi
if [ ! -e "$other/raw" ]; then pass "a refused setup leaves no content folders behind"
else fail "a refused setup leaves no content folders behind" "$(ls "$other")"; fi
case "$out" in *second-brain*) pass "and says what the folder may be named";; *) fail "and says what the folder may be named" "$out";; esac

wt="$T/worktrees/second-brain"
git -C "$good" worktree add -q "$wt" 2>/dev/null
out="$(setup "$wt")"; code=$?
if [ "$code" -ne 0 ] && [ ! -e "$wt/BRAIN.md" ]; then pass "it refuses a worktree"
else fail "it refuses a worktree" "exit $code: $out"; fi

# The house rules take the outermost second-brain folder for the root, so a brain
# inside another would have its raw/ unguarded.
nested="$T/second-brain/old/second-brain"
brain "$nested"
out="$(setup "$nested")"; code=$?
if [ "$code" -ne 0 ] && [ ! -e "$nested/BRAIN.md" ] && [ ! -e "$nested/scripts" ]; then pass "it refuses a clone inside another second-brain folder"
else fail "it refuses a clone inside another second-brain folder" "exit $code: $out"; fi

copy="$T/copy/second-brain"
mkdir -p "$copy"; cp -R "$good/bin" "$good/plugins" "$copy/"
out="$(setup "$copy")"; code=$?
if [ "$code" -ne 0 ] && [ ! -e "$copy/BRAIN.md" ]; then pass "it refuses a folder that isn't a clone"
else fail "it refuses a folder that isn't a clone" "exit $code: $out"; fi

# A brain's folder may be named second-brain-<suffix> too (#126).
suffixed="$T/Studio/second-brain-studio"
brain "$suffixed"
out="$(setup "$suffixed")"; code=$?
if [ "$code" -eq 0 ] && [ -f "$suffixed/BRAIN.md" ]; then pass "it marks a second-brain-<suffix> folder"
else fail "it marks a second-brain-<suffix> folder" "exit $code: $out"; fi
case "$(setup "$other")" in *"second-brain-<suffix>"*) pass "a refused name is told the pattern";; *) fail "a refused name is told the pattern" "$(setup "$other")";; esac
for name in second-brain- second-brainy my-second-brain; do
  brain "$T/names/$name"
  out="$(setup "$T/names/$name")"; code=$?
  if [ "$code" -ne 0 ] && [ ! -e "$T/names/$name/BRAIN.md" ]; then pass "it refuses a folder named $name"
  else fail "it refuses a folder named $name" "exit $code: $out"; fi
done
nested="$T/second-brain-work/old/second-brain"
brain "$nested"
out="$(setup "$nested")"; code=$?
if [ "$code" -ne 0 ] && [ ! -e "$nested/BRAIN.md" ]; then pass "it refuses a clone inside a second-brain-<suffix> folder"
else fail "it refuses a clone inside a second-brain-<suffix> folder" "exit $code: $out"; fi

# A folder of the pattern that already holds someone's files, and no BRAIN.md,
# is never taken over (#126). The brain's own content is gitignored, so a brain
# from before BRAIN.md is still set up.
occupied="$T/Notes/second-brain"
brain "$occupied"; mkdir -p "$T/Notes/second-brain-2"
echo "my note" > "$occupied/a note.md"
for i in $(seq 1 3000); do echo x > "$occupied/n$i.md"; done  # more than a pipe holds
out="$(setup "$occupied")"; code=$?
if [ "$code" -ne 0 ] && [ ! -e "$occupied/BRAIN.md" ] && [ ! -e "$occupied/scripts" ]; then pass "it refuses a folder that already holds someone's files"
else fail "it refuses a folder that already holds someone's files" "exit $code: $out"; fi
case "$out" in *second-brain-3*) pass "and offers a free name in the pattern";; *) fail "and offers a free name in the pattern" "$out";; esac
case "$out" in *"house rules"*refuse*renamed*) pass "and says the house rules refuse Cowork there until it is renamed";; *) fail "and says the house rules refuse Cowork there until it is renamed" "$out";; esac
kept="$T/Old/second-brain"
brain "$kept"; mkdir -p "$kept/raw" "$kept/wiki" "$kept/projects/acme" "$kept/.claude/worktrees/x"
echo x > "$kept/raw/a.md"; echo x > "$kept/OWNER.md"; echo x > "$kept/projects/acme/state.md"
echo x > "$kept/CLAUDE.local.md"; echo x > "$kept/.claude/observations.jsonl"; echo x > "$kept/.claude/worktrees/x/a"
out="$(setup "$kept")"; code=$?
if [ "$code" -eq 0 ] && [ -f "$kept/BRAIN.md" ]; then pass "it marks a brain from before BRAIN.md, content and all"
else fail "it marks a brain from before BRAIN.md, content and all" "exit $code: $out"; fi
echo "my note" > "$suffixed/a note.md"
out="$(setup "$suffixed")"; code=$?
if [ "$code" -eq 0 ]; then pass "a folder already set up is never refused for its files"
else fail "a folder already set up is never refused for its files" "exit $code: $out"; fi

# Renamed within the pattern, it is still a brain, and still guarded.
mv "$suffixed" "$T/Studio/second-brain-work"
out="$(setup "$T/Studio/second-brain-work")"; code=$?
if [ "$code" -eq 0 ] && [ -f "$T/Studio/second-brain-work/BRAIN.md" ]; then pass "renamed within the pattern, it is still set up"
else fail "renamed within the pattern, it is still set up" "exit $code: $out"; fi

# --- the plugin's setup skill: no clone needed (#128) ------------------------------
SKILL="$REPO/plugins/second-brain/skills/setup/SKILL.md"
if [ -f "$SKILL" ]; then pass "the plugin carries a setup skill"
else fail "the plugin carries a setup skill" "no $SKILL"; fi
skill="$(cat "$SKILL" 2>/dev/null)"
says() { # says <label> <text> <fixed string>
  case "$2" in *"$3"*) pass "$1";; *) fail "$1" "doesn't say: $3";; esac
}
says "it reads the pattern from the plugin's list" "$skill" "hooks/brain-names"
says "it checks everything before it writes anything" "$skill" "before it writes anything"
says "it refuses a name outside the pattern" "$skill" "is named outside the pattern"
says "it refuses a brain inside another" "$skill" "inside another"
says "it refuses an occupied folder, as bin/brain setup does" "$skill" "won't take it over"
says "run again, it leaves a set-up folder as it is" "$skill" "leave it as it is"
says "it never overwrites BRAIN.md" "$skill" "set -o noclobber"
says "it writes BRAIN.md by the folder's full path" "$skill" "cat > <folder>/BRAIN.md"
says "it reads lessons only once the folder holds BRAIN.md" "$skill" "Only once the folder holds \`BRAIN.md\`"
says "a failed script copy stops setup" "$skill" "stop: setup isn't done"
says "it makes the stamped script copy, as AGENTS.md Scripts says" "$skill" "\`AGENTS.md\` *Scripts*"
says "it tells the owner to make projects on the desktop" "$skill" "A project made on the phone never has the brain's folder"
# What a phone session does in a desktop-made project, as probed (#147): no folder at first, then it asks.
says "it says when the phone's behaviour was checked" "$skill" "checked on the phone on 2026-11-28"
says "a phone session starts with no folder connected" "$skill" "starts with no folder connected"
says "the phone session asks for access to the brain folder" "$skill" "asks for access to the brain folder"
says "it reaches the folder once the owner approves on the phone" "$skill" "reaches it once the owner approves on the phone"
says "a new phone session asks again after the owner declines" "$skill" "a new session asks again"
case "$skill" in *"opened later on the phone, reads its folder"*) fail "it no longer promises the phone reads the folder unasked" "still says: opened later on the phone, reads its folder";; *) pass "it no longer promises the phone reads the folder unasked";; esac
says "it ends with the guard check, naming one plugin" "$skill" "naming the \`second-brain\` plugin alone"
says "it needs only the plugin" "$skill" "It needs only this plugin"
# A fresh brain has no lessons/ yet, so listing them can't be reported as a failure (#95).
says "a brain with no lessons/setup/ has none waiting" "$skill" "no \`lessons/setup/\` has none waiting"
says "it offers to walk the owner through making the first project" "$skill" "walk you through making your first project"
# BRAIN.md is the same file whichever setup wrote it: its sentence about keeping it there.
keep="A session takes the folder that holds this file for the brain"
says "bin/brain setup's BRAIN.md says what it is for" "$(cat "$good/BRAIN.md")" "$keep"
says "the skill's BRAIN.md says the same" "$skill" "$keep"

[ "$fails" -eq 0 ] || { printf '\n%d failed\n' "$fails"; exit 1; }
printf '\nall passed\n'
