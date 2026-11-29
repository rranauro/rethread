#!/usr/bin/env bash
# Tests for scripts/slugify and scripts/archive-file. Runs against a throwaway copy
# of the plugin's scripts/ in a temp dir, so the real raw/ and archive/ are never touched.
#
#   tests/archive-file.sh
set -uo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
fails=0
pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n     %s\n' "$1" "$2"; fails=$((fails+1)); }
eq()   { if [ "$2" = "$3" ]; then pass "$1"; else fail "$1" "expected '$3', got '$2'"; fi; }

sandbox() {
  local dir; dir="$(mktemp -d)"
  mkdir -p "$dir/raw" "$dir/archive"
  bash "$REPO/plugins/rethread/scripts/copy-scripts" "$dir" >/dev/null
  printf '%s' "$dir"
}

# --- slugify: date goes at the end -------------------------------------------
eq "date-first name moves its date to the end" \
  "$("$REPO/plugins/rethread/scripts/slugify" "2026-08-22-this-week-in-claude-code-design-concise-output.md")" \
  "this-week-in-claude-code-design-concise-output-2026-08-22.md"

eq "export noise is stripped and the date normalised" \
  "$("$REPO/plugins/rethread/scripts/slugify" "Some Horrible Name - 2026_08_24 13_59 EDT.md")" \
  "some-horrible-name-2026-08-24.md"

eq "yt- prefix is kept" \
  "$("$REPO/plugins/rethread/scripts/slugify" "yt-first-10-customers-explained.md")" \
  "yt-first-10-customers-explained.md"

eq "a name with no date is just slugified" \
  "$("$REPO/plugins/rethread/scripts/slugify" "My Note (draft).md")" \
  "my-note.md"

eq "an already-conforming date-last name is unchanged" \
  "$("$REPO/plugins/rethread/scripts/slugify" "editor-feedback-2026-08-27.md")" \
  "editor-feedback-2026-08-27.md"

# --- archive-file: verified move ---------------------------------------------
S="$(sandbox)"
printf 'hello\nworld\n' > "$S/raw/2026-10-08-some-note.md"
out="$(cd "$S" && scripts/archive-file raw/2026-10-08-some-note.md)"
eq "prints the date-last archive path" "$out" "archive/some-note-2026-10-08.md"
[ ! -e "$S/raw/2026-10-08-some-note.md" ] && pass "raw file is gone after the move" \
  || fail "raw file is gone after the move" "still present"
eq "archived bytes match the original" "$(cat "$S/archive/some-note-2026-10-08.md")" "$(printf 'hello\nworld\n')"

# Collision: never overwrite, suffix instead. --name-only predicts the same
# name (collision included) without moving anything.
printf 'second\n' > "$S/raw/2026-10-08-some-note.md"
out="$(cd "$S" && scripts/archive-file --name-only raw/2026-10-08-some-note.md)"
eq "--name-only predicts the collision suffix" "$out" "archive/some-note-2026-10-08-2.md"
[ -e "$S/raw/2026-10-08-some-note.md" ] && [ ! -e "$S/archive/some-note-2026-10-08-2.md" ] \
  && pass "--name-only moves nothing" || fail "--name-only moves nothing" "a file moved"
out="$(cd "$S" && scripts/archive-file raw/2026-10-08-some-note.md)"
eq "collision gets a -2 suffix" "$out" "archive/some-note-2026-10-08-2.md"
eq "the existing archive entry is untouched" "$(cat "$S/archive/some-note-2026-10-08.md")" "$(printf 'hello\nworld\n')"

# Runs from any cwd: paths resolve against the repo, not the caller.
printf 'x\n' > "$S/raw/elsewhere.md"
out="$(cd / && "$S/scripts/archive-file" "$S/raw/elsewhere.md")"
eq "works when called from outside the repo" "$out" "archive/elsewhere.md"

# Missing source is an error, and nothing is created.
if (cd "$S" && scripts/archive-file raw/nope.md) >/dev/null 2>&1; then
  fail "missing source exits non-zero" "exited 0"
else pass "missing source exits non-zero"; fi

# A path written another way, but to a file that is in raw/, still archives it.
printf 'dotted\n' > "$S/raw/dotted.md"
out="$(cd "$S/scripts" && ./archive-file ../archive/../raw/dotted.md)"
eq "a path through .. into raw/ archives" "$out" "archive/dotted.md"
ln -s "$S" "$S/brain-link"
printf 'linked\n' > "$S/raw/linked-folder.md"
out="$(cd / && "$S/scripts/archive-file" "$S/brain-link/raw/linked-folder.md")"
eq "a path through a link to the rethread folder archives" "$out" "archive/linked-folder.md"
mkdir "$S/raw/sub"
printf 'sub\n' > "$S/raw/sub/nested.md"
out="$(cd "$S/raw/sub" && ../../scripts/archive-file nested.md)"
eq "a file in a folder of raw/ archives, named from inside it" "$out" "archive/nested.md"
eq "every move added its index line" "$(cut -f2,3 "$S/archive/INDEX.tsv" | tail -n 3)" \
  "$(printf 'dotted.md\tdotted.md\nlinked-folder.md\tlinked-folder.md\nnested.md\tnested.md')"
if [ "$S/raw" -ef "$S/RAW" ]; then  # the Mac's disk ignores case
  printf 'case\n' > "$S/raw/case.md"
  eq "raw/ typed in another case archives" "$(cd "$S" && scripts/archive-file RAW/case.md)" "archive/case.md"
fi

# CDPATH must not send the script's own cd to another folder with a scripts/ in it.
OUT="$(mktemp -d)"
mkdir -p "$OUT/raw" "$OUT/scripts"
printf 'cdpath\n' > "$S/raw/cdpath.md"
eq "CDPATH naming a folder with its own scripts/ changes nothing" \
  "$(cd "$S" && CDPATH="$OUT" scripts/archive-file raw/cdpath.md 2>&1)" "archive/cdpath.md"

# --- archive-file: refuses what isn't in raw/ -----------------------------------
# Everything in the sandbox and outside it: each path, where a link points, and
# each file's bytes.
state() { { find "$S" "$OUT" -exec ls -ld {} +; find "$S" "$OUT" -type f -exec cksum {} +; } | LC_ALL=C sort; }
# refuses <why> <what> <cwd> <path>: with and without --name-only, it exits
# non-zero, prints no archive path, gives that reason, and changes nothing.
refuses() {
  local why="$1" what="$2" cwd="$3" path="$4" opt label before out
  before="$(state)"
  for opt in "" --name-only; do
    label="refuses $what${opt:+ ($opt)}"
    if out="$(cd "$cwd" && "$S/scripts/archive-file" ${opt:+"$opt"} "$path" 2>"$ERR")"; then
      fail "$label" "exited 0, printed '$out'"
    elif [ -n "$out" ] || ! grep -qF "refused $path: $why" "$ERR"; then
      fail "$label" "stdout '$out', stderr '$(cat "$ERR")'"
    elif [ "$before" != "$(state)" ]; then
      fail "$label" "something changed"
    else pass "$label"; fi
  done
}
ERR="$(mktemp)"
mkdir -p "$S/wiki" "$S/raw-old"
for f in "$S/AGENTS.md" "$S/wiki/entry.md" "$S/raw-old/x.md" "$OUT/raw/outside.md" "$S/raw/here.md"; do
  printf 'keep %s\n' "$f" > "$f"
done
ln -s ../AGENTS.md "$S/raw/agents-link.md"
ln -s here.md "$S/raw/here-link.md"
ln -s raw/here.md "$S/here-link.md"
ln -s ../wiki "$S/raw/wiki-link"

NOT_IN="it is not in $S/raw/"
refuses "$NOT_IN" "a file at the top of the rethread folder" "$S" AGENTS.md
refuses "$NOT_IN" "its absolute path" / "$S/AGENTS.md"
refuses "$NOT_IN" "a path that leaves raw/ through .." "$S" raw/../AGENTS.md
refuses "$NOT_IN" "a path that leaves raw/ from inside it" "$S/raw" ../AGENTS.md
refuses "$NOT_IN" "a file in another folder" "$S" wiki/entry.md
refuses "$NOT_IN" "an archived file" "$S" archive/elsewhere.md
refuses "$NOT_IN" "a folder whose name starts with raw" "$S" raw-old/x.md
refuses "$NOT_IN" "another folder called raw" "$OUT" raw/outside.md
refuses "it is a link" "a link in raw/ to a file elsewhere" "$S" raw/agents-link.md
refuses "it is a link" "a link in raw/ to a file in raw/" "$S" raw/here-link.md
refuses "it is a link" "a link elsewhere to a file in raw/" "$S" here-link.md
refuses "$NOT_IN" "a file reached through a linked folder in raw/" "$S" raw/wiki-link/entry.md

# With raw/ itself a link, what it leads to isn't the rethread folder's raw/.
rm -rf "$S/raw"; ln -s . "$S/raw"
refuses "$S/raw/ is a link" "every file when raw/ is a link" "$S" raw/AGENTS.md

# A checkout with no raw/ (a worktree) archives nothing.
rm "$S/raw"
refuses "$NOT_IN" "every file when there is no raw/" "$OUT" raw/outside.md

rm -rf "$S" "$OUT" "$ERR"

# --- translate calls archive-file and leaves the naming to it -------------------
# The rules above are archive-file's to enforce, so translate's prompt says only
# how to call it: preview the name, move, and check the printed path.
T="$REPO/prompts/translate.md"
for rule in "Lowercase ASCII" "Transliterate" "-yyyy-mm-dd" "\`-2\`" "\`yt-\`"; do
  if grep -qF -- "$rule" "$T"; then fail "translate does not restate the filename rule: $rule" "still in prompts/translate.md"
  else pass "translate does not restate the filename rule: $rule"; fi
done
for call in "scripts/archive-file --name-only" "compare the path the move prints"; do
  if grep -qF -- "$call" "$T"; then pass "translate says: $call"
  else fail "translate says: $call" "not found in prompts/translate.md"; fi
done

echo
[ "$fails" -eq 0 ] && { echo "all passed"; exit 0; } || { echo "$fails failed"; exit 1; }
