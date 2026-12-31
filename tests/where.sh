#!/usr/bin/env bash
# Checks bin/brain where: how a Claude Code session in the rethread folder's
# repository finds the owner's rethread folder. The folder is set once per clone,
# in its git config (brain.folder), so the main checkout and each of its
# worktrees find the same one, wherever on the Mac it is. It is named only when
# it holds BRAIN.md, and where none is found it says why and fails, so whatever
# reads it can say so or skip.
# Guards: what an install receives and how the plugin is developed and released: bin/brain where and backup, and AGENTS.md on the one kind of install.
#
#   tests/where.sh
set -uo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
fails=0
pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n     %s\n' "$1" "$2"; fails=$((fails+1)); }

T="$(cd "$(mktemp -d)" && pwd -P)"; trap 'rm -rf "$T"' EXIT
# A clone to ask, with a worktree of its own.
clone="$T/dev/repo"
mkdir -p "$clone/bin" "$clone/plugins/rethread"
cp "$REPO/bin/brain" "$clone/bin/"
cp -R "$REPO/plugins/rethread/scripts" "$clone/plugins/rethread/"
git -C "$clone" init -q
git -C "$clone" add -A
git -C "$clone" -c user.name=t -c user.email=t@example.com commit -qm x
git -C "$clone" worktree add -q "$clone/.claude/worktrees/w" -b w
where() { (cd "$T" && "$1/bin/brain" where "${@:2}") 2>&1; }

out="$(where "$clone")"; code=$?
if [ "$code" -ne 0 ]; then pass "with no folder set, it fails"
else fail "with no folder set, it fails" "exit 0: $out"; fi
case "$out" in *"bin/brain where <folder>"*) pass "and says how to set one";; *) fail "and says how to set one" "$out";; esac
if [ ! -e "$clone/raw" ] && [ ! -e "$clone/wiki" ]; then pass "it makes no content folders in the checkout"
else fail "it makes no content folders in the checkout" "$(ls "$clone")"; fi

brain="$T/Some Folder/second-brain-home"
mkdir -p "$brain"
out="$(where "$clone" "$brain")"; code=$?
if [ "$code" -ne 0 ] && [ -z "$(git -C "$clone" config --get brain.folder)" ]; then pass "it won't set a folder with no BRAIN.md"
else fail "it won't set a folder with no BRAIN.md" "exit $code: $out"; fi
case "$out" in *RETHREAD.md*BRAIN.md*) pass "and says that is why";; *) fail "and says that is why" "$out";; esac

echo "# This folder is a rethread folder" > "$brain/BRAIN.md"
out="$(where "$clone" "$brain/../second-brain-home")"; code=$?
if [ "$code" -eq 0 ] && [ "$(git -C "$clone" config --get brain.folder)" = "$brain" ]; then pass "it sets a rethread folder, by its real path"
else fail "it sets a rethread folder, by its real path" "exit $code: $out; set: $(git -C "$clone" config --get brain.folder)"; fi

out="$(where "$clone")"; code=$?
if [ "$code" -eq 0 ] && [ "$out" = "$brain" ]; then pass "the main checkout finds it, spaces in its path included"
else fail "the main checkout finds it, spaces in its path included" "exit $code: $out"; fi
out="$(where "$clone/.claude/worktrees/w")"; code=$?
if [ "$code" -eq 0 ] && [ "$out" = "$brain" ]; then pass "a worktree finds the same one"
else fail "a worktree finds the same one" "exit $code: $out"; fi

# A backup from a worktree copies the merged plugin's scripts, not the branch's.
wt="$clone/.claude/worktrees/w"
echo "0.0.0-branch" > "$wt/plugins/rethread/scripts/VERSION"
out="$(cd "$T" && BRAIN_BACKUP_DIR="$T/backups" "$wt/bin/brain" backup 2>&1)"; code=$?
if [ "$code" -eq 0 ] && ls "$T/backups"/second-brain-*_second-brain-home.tgz >/dev/null 2>&1; then pass "backup snapshots the rethread folder, from a worktree too"
else fail "backup snapshots the rethread folder, from a worktree too" "exit $code: $out"; fi
if cmp -s "$brain/scripts/VERSION" "$clone/plugins/rethread/scripts/VERSION"; then pass "and copies the main checkout's scripts into it, never the worktree's"
else fail "and copies the main checkout's scripts into it, never the worktree's" "VERSION: $(cat "$brain/scripts/VERSION" 2>&1)"; fi
echo "999.0.0" > "$brain/scripts/VERSION"
(cd "$T" && BRAIN_BACKUP_DIR="$T/backups" "$clone/bin/brain" backup >/dev/null 2>&1)
if [ "$(cat "$brain/scripts/VERSION")" = "999.0.0" ]; then pass "a newer copy, from a later plugin, is never taken back"
else fail "a newer copy, from a later plugin, is never taken back" "VERSION: $(cat "$brain/scripts/VERSION")"; fi

# A folder set up after the rename holds RETHREAD.md instead (#6), and is named the same.
rm "$brain/BRAIN.md"; echo "# This folder is a rethread folder" > "$brain/RETHREAD.md"
out="$(where "$clone")"; code=$?
if [ "$code" -eq 0 ] && [ "$out" = "$brain" ]; then pass "a folder holding RETHREAD.md is named too"
else fail "a folder holding RETHREAD.md is named too" "exit $code: $out"; fi
out="$(where "$clone" "$brain")"; code=$?
if [ "$code" -eq 0 ]; then pass "and can be set"
else fail "and can be set" "exit $code: $out"; fi

rm "$brain/RETHREAD.md"
out="$(where "$clone")"; code=$?
if [ "$code" -ne 0 ]; then pass "a folder that no longer holds BRAIN.md isn't named"
else fail "a folder that no longer holds BRAIN.md isn't named" "exit 0: $out"; fi
case "$out" in *"$brain"*RETHREAD.md*BRAIN.md*) pass "and it says which folder, and why";; *) fail "and it says which folder, and why" "$out";; esac

rm -rf "$brain"
out="$(where "$clone")"; code=$?
if [ "$code" -ne 0 ]; then pass "a folder that is gone isn't named"
else fail "a folder that is gone isn't named" "exit 0: $out"; fi

# --- the rules say so, and nothing says otherwise -----------------------------------
says="There is one kind of install: an owner's rethread folder, wherever it is on the Mac. The repository is where rethread is developed and holds no content. A Claude Code session finds the rethread folder; it never is one."
if grep -qF -- "$says" "$REPO/plugins/rethread/rules/AGENTS.md"; then pass "the shared rules say there is one kind of install, and the repository holds no content"
else fail "the shared rules say there is one kind of install, and the repository holds no content" "AGENTS.md doesn't say: $says"; fi
# Content found at the main checkout, or a checkout needing it, is what having one kind of install did away with.
hits="$(git -C "$REPO" grep -n -i -E "content (lives|is) (only )?(in|at) (the )?(mac's )?main checkout|main checkout's (path|paths|owner\.md|scripts/|tests/projects)|content is the main checkout|holds no content \(it stays in the main checkout" -- plugins .claude-plugin)"
if [ -z "$hits" ]; then pass "nothing that ships puts content in the main checkout"
else fail "nothing that ships puts content in the main checkout" "$hits"; fi

[ "$fails" -eq 0 ] && echo "all passed" || { echo "$fails failed"; exit 1; }
