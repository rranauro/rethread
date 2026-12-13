#!/usr/bin/env bash
# Checks that no tracked file names the owner (#91). Their name is in OWNER.md,
# which is content, so it is read from the rethread folder bin/brain where names
# (#140), the same from the main checkout and each of its worktrees.
# A name can be an ordinary word, so it is looked for only in a linked worktree:
# that is where rethread is developed (CLAUDE.md), and an owner who only uses it
# has none. Anywhere else the check says it was skipped, and passes.
# Guards: how the plugin is developed and released: no tracked file naming the owner.
#
#   tests/owner-name.sh
#
# An owner whose name is an ordinary word has that word left out, on their machine
# only, with: git config --add brain.notNames <word>. Their full name still counts.
set -uo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
fails=0
pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n     %s\n' "$1" "$2"; fails=$((fails+1)); }

# check <dir>: prints "named <path>:<line>" for each place a file that is tracked,
# or is new and would be, names the owner; or "skip <why>"; or nothing. The name
# is read, and looked for, as bin/leaks.py does for what the plugin ships.
check() {
  python3 -I - "$1" "$REPO/bin" <<'PY'
import pathlib, sys

top = pathlib.Path(sys.argv[1])
sys.path.insert(0, sys.argv[2])
import leaks

def skip(why):
    print("skip", why)
    sys.exit()

if not leaks.in_worktree(top):
    skip("this isn't a worktree, where rethread is developed")
names, why = leaks.owner(top, leaks.brain_folder(top))
if why:
    skip(why)
for found in leaks.scan(top, [], {"named": leaks.pattern(names)}, repos_ok=True):
    print(found)
PY
}

# --- this checkout ----------------------------------------------------------------
# With this machine's git config, which says what it ignores.
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE
label="no tracked file names the owner"
if ! found="$(check "$REPO" 2>&1)"; then fail "$label" "$found"
else case "$found" in
  '') pass "$label" ;;
  skip*) printf 'skip %s: %s\n' "$label" "${found#skip }" ;;
  *) fail "$label" "say the owner instead, or if it is an ordinary word, see the top of tests/owner-name.sh:
$(sed 's/^named /       /' <<<"$found")" ;;
esac; fi

# --- the check itself ------------------------------------------------------------
# On a throwaway brain and a worktree of it, with an owner who is no one.
TMP="$(cd "$(mktemp -d)" && pwd -P)"; trap 'rm -rf "$TMP"' EXIT
M="$TMP/main"; W="$TMP/work"; B="$TMP/second-brain"
export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null
export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t
# Their file is the form filled in, so the form keeps the line the check reads.
owner_is() { sed "s|^\(- \*\*Name:\*\* \).*|\1$1|" "$REPO/plugins/rethread/rules/templates/OWNER.md" > "$B/OWNER.md"; }
mkdir -p "$M/bin" "$B"
cp "$REPO/bin/brain" "$M/bin/"
printf '# a rethread folder\n' > "$B/BRAIN.md"
printf '/OWNER.md\n' > "$M/.gitignore"
printf 'The owner says so.\n' > "$M/README.md"
git -C "$M" init -q && git -C "$M" add -A && git -C "$M" commit -qm start && git -C "$M" worktree add -q "$W" -b work
"$M/bin/brain" where "$B" >/dev/null 2>&1
owner_is 'Examplia Ownerby'

is() { # is <label> <expected> [<dir>]
  local got; got="$(check "${3:-$W}" 2>&1)"
  if [ "$got" = "$2" ]; then pass "$1"; else fail "$1" "expected '$2', got '$got'"; fi
}
# in_file <label> <path> <text> <expected>: what it says of one new file.
in_file() {
  mkdir -p "$W/$(dirname "$2")"; printf '%b' "$3" > "$W/$2"
  is "$1" "$4"; rm -f "$W/$2"
}

is "text that says the owner is fine" ""
in_file "a file not added yet is found, with its line" new.md 'One.\nAs Examplia decided.\n' 'named new.md:2'
in_file "a possessive is found" new.md "Examplia's raw files.\n" 'named new.md:1'
in_file "a slug is found, in any case" new.md 'yt-ownerby-talk.md\n' 'named new.md:1'
in_file "a longer word that holds the name is fine" new.md 'examplian xownerbyx ownerby2\n' ''
in_file "a file's name is found" notes-examplia-kept.md 'Nothing.\n' "named notes-…-kept.md (the file's name)"
ln -s /Users/Examplia/nowhere.md "$W/link"
is "a link to a path that names the owner is found" 'named link:1'
rm "$W/link"
in_file "what git ignores isn't checked" OWNER.md 'Examplia\n' ''
in_file "a binary file isn't read" new.bin 'a\0Examplia\n' ''
printf 'Examplia.\n' >> "$W/README.md"
is "a change to a tracked file is found before it is committed" 'named README.md:2'
git -C "$W" commit -qam named
is "a committed one is found" 'named README.md:2'
printf 'The owner says so.\n' > "$W/README.md"; git -C "$W" commit -qam fixed

in_file "who made a plugin is authorship" plugins/p/.claude-plugin/plugin.json \
  '{\n  "author": {\n    "name": "Examplia Ownerby"\n  }\n}\n' ''
in_file "the rest of a manifest is checked" plugins/p/.claude-plugin/plugin.json \
  '{\n  "author": {"name": "Examplia"},\n  "description": "For Examplia."\n}\n' 'named plugins/p/.claude-plugin/plugin.json:3'
in_file "an author field anywhere else is checked" a.json '{"author": {"name": "Examplia"}}\n' 'named a.json:1'
in_file "a repository given to gh is fine" new.md 'gh issue create -R Ownerby-co/shop\ngh issue list --repo=Ownerby-co/shop\n' ''

# --- a name that is an ordinary word, or says more than a name -----------------------
owner_is 'Paper Ownerby'
in_file "an ordinary word is found until it is left out" new.md 'On paper.\n' 'named new.md:1'
git -C "$M" config --add brain.notNames paper
in_file "a word left out is fine" new.md 'On paper.\n' ''
in_file "the rest of the name still counts" new.md 'Ownerby.\n' 'named new.md:1'
git -C "$M" config --add brain.notNames ownerby
in_file "a name whose every word is left out counts in full" new.md 'Ownerby paper.\nBy Paper\nOwnerby.\n' 'named new.md:2'
owner_is 'Paper'
is "a name left out whole is said to be skipped" "skip git config brain.notNames leaves the owner's whole name out"
owner_is 'Paper van Ownerby (They/Them)'
in_file "in full, it is every word of the name" new.md 'Paper, van, Ownerby!\nPaper Ownerby.\n' 'named new.md:1'
git -C "$M" config --unset-all brain.notNames
owner_is 'Examplia van Ownerby (They/Them), call me Exi'
in_file "only the name's own words count" new.md 'They call me, them, van.\n' ''
in_file "what the owner is called counts" new.md 'Exi.\n' 'named new.md:1'
owner_is 'Éxamplia'
in_file "an accent may be written either way" new.md 'E\xcc\x81xamplia\n' 'named new.md:1'
in_file "or left out, as a slug does" yt-examplia-talk.md 'Nothing.\n' "named yt-…-talk.md (the file's name)"
owner_is "Examplia O’Ownerby"
in_file "an apostrophe may be another, or a slug's" new.md "O'Ownerby\no-ownerby-talk\nOOwnerby\n" 'named new.md:1
named new.md:2
named new.md:3'

# --- where it is skipped ---------------------------------------------------------------
owner_is 'Examplia Ownerby'
printf 'Examplia.\n' > "$M/README.md"; git -C "$M" commit -qam named
NOT_WORK="skip this isn't a worktree, where rethread is developed"
is "an install whose owner doesn't develop the rethread folder is skipped" "$NOT_WORK" "$M"
git clone -q "$M" "$TMP/clone"
is "a fresh clone is skipped" "$NOT_WORK" "$TMP/clone"
owner_is '_nothing yet_'
is "an owner who gave no name is skipped" "skip the rethread folder's OWNER.md gives no name"
rm "$B/OWNER.md"
is "a rethread folder with no OWNER.md is skipped" "skip the rethread folder has no OWNER.md"
git -C "$M" config --unset brain.folder
is "a clone with no rethread folder set is skipped" "skip bin/brain where names no rethread folder for this clone"

echo
[ "$fails" -eq 0 ] && { echo "all passed"; exit 0; } || { echo "$fails failed"; exit 1; }
