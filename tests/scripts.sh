#!/usr/bin/env bash
# Checks the scripts a curator runs against content (#121): the plugin carries
# them in its scripts/, a session runs them from a copy in the rethread folder's own
# scripts/, and that copy is stamped by the plugin's scripts/VERSION. A copy with
# no stamp, or one whose stamp differs from the plugin's, is made again, byte for
# byte, before any script runs; a copy whose stamp matches is left as it is.
#
#   tests/scripts.sh
set -uo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PLUGIN="$REPO/plugins/rethread"
SRC="$PLUGIN/scripts"
fails=0
pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n     %s\n' "$1" "$2"; fails=$((fails+1)); }

# --- the plugin carries every script a curator runs, and what they import -------
for s in filing archive-file next-steps slugify backup check-wiki check-sources check-captures frontmatter.py capture.py copy-scripts VERSION; do
  if [ -f "$SRC/$s" ]; then pass "the plugin carries scripts/$s"
  else fail "the plugin carries scripts/$s" "missing"; fi
done
# tests/save-skill.sh holds VERSION equal to plugin.json's version.
version="$(cat "$SRC/VERSION" 2>/dev/null)"
# Only what the maintainer runs is left in bin/.
for s in filing archive-file lessons slugify frontmatter.py; do
  if [ -e "$REPO/bin/$s" ]; then fail "bin/ no longer holds $s" "bin/$s is still there: its master is scripts/$s in the plugin"
  else pass "bin/ no longer holds $s"; fi
done

# The guard treats a script in a rethread folder's copy as the rethread folder's own only if
# the plugin ships it, so its list is the plugin's scripts a session runs.
# Files only: a Python that imported frontmatter from the plugin's own folder may
# have left __pycache__/ there, which copy-scripts never copies. A script a session
# runs has no extension, and a .py file is a module the scripts import, never run.
shipped="$(cd "$SRC" && for f in *; do [ -f "$f" ] && echo "$f"; done | grep -vx -e VERSION -e '.*\.py' | LC_ALL=C sort | xargs)"
guarded="$(python3 -I -B -c 'import sys; sys.path.insert(0, sys.argv[1]); import brain; print(*sorted(brain.SCRIPTS))' "$PLUGIN/hooks" | tr ' ' '\n' | LC_ALL=C sort | xargs)"
if [ "$shipped" = "$guarded" ]; then pass "the guard names the scripts the plugin ships, and no others"
else fail "the guard names the scripts the plugin ships, and no others" "plugin: $shipped / hooks/brain.py: $guarded"; fi

# --- the copy, in a throwaway brain ---------------------------------------------
S="$(mktemp -d)"
trap 'rm -rf "$S"' EXIT
B="$S/brain"
mkdir -p "$B"
run() { out="$(bash "$SRC/copy-scripts" "$@" 2>&1)"; status=$?; }
same() { diff -r -x __pycache__ "$SRC" "$B/scripts" >/dev/null 2>&1; }

run "$B"
if [ "$status" -eq 0 ] && same; then pass "a folder with no copy gets one, byte for byte"
else fail "a folder with no copy gets one, byte for byte" "exit $status: $out"; fi
if [ "$(cat "$B/scripts/VERSION" 2>/dev/null)" = "$version" ]; then pass "the copy is stamped with the plugin's version"
else fail "the copy is stamped with the plugin's version" "$(cat "$B/scripts/VERSION" 2>/dev/null)"; fi
case "$out" in *"copied"*"$version"*) pass "it says it copied, and which version" ;;
  *) fail "it says it copied, and which version" "$out" ;; esac

# A matching stamp copies nothing, even over a file that differs.
printf '# changed\n' >> "$B/scripts/slugify"
run "$B"
if [ "$status" -eq 0 ] && grep -q '# changed' "$B/scripts/slugify"; then pass "a copy whose stamp matches is run as it is"
else fail "a copy whose stamp matches is run as it is" "exit $status: $out"; fi
case "$out" in *"up to date"*) pass "it says the copy is up to date" ;;
  *) fail "it says the copy is up to date" "$out" ;; esac

# A stamp that differs is copied again, the changed file included.
printf '0.0.1\n' > "$B/scripts/VERSION"
run "$B"
if [ "$status" -eq 0 ] && same; then pass "a copy whose stamp differs is copied again"
else fail "a copy whose stamp differs is copied again" "exit $status: $out"; fi
case "$out" in *"0.0.1"*) pass "it says which version it replaced" ;;
  *) fail "it says which version it replaced" "$out" ;; esac

# A copy that died before its stamp was written is copied again.
rm "$B/scripts/VERSION"
printf 'half\n' > "$B/scripts/next-steps"
run "$B"
if [ "$status" -eq 0 ] && same; then pass "a copy with no stamp is copied again"
else fail "a copy with no stamp is copied again" "exit $status: $out"; fi

# The copy runs from the rethread folder, without an execute bit (a Cowork write
# sets none), and takes that folder for the rethread folder.
chmod -x "$B/scripts/"*
mkdir -p "$B/raw" "$B/archive" "$B/projects/rethread/next"
printf -- '---\ntitle: "x"\ndate: 2026-11-20\nsource: cowork-conversation\nproject: intake\n---\n\nbody\n' > "$B/raw/note-x-2026-11-20.md"
printf -- '---\nstatus: open\nopened: 2026-11-20\nclosed:\n---\n# A step\n\nWhy.\n' > "$B/projects/rethread/next/2026-11-20-a-step.md"
if [ "$(cd "$B" && python3 scripts/filing lock "a check" && python3 scripts/filing unlock "a check")" = "lock taken by a check
lock released" ]; then pass "filing runs from the copy"
else fail "filing runs from the copy" "$(cd "$B" && python3 scripts/filing lock "a check" 2>&1)"; fi
if (cd "$B" && python3 scripts/next-steps open rethread) | grep -qF "A step"; then pass "next-steps runs from the copy"
else fail "next-steps runs from the copy" "$(cd "$B" && python3 scripts/next-steps open rethread 2>&1)"; fi
out="$(cd "$B" && bash scripts/archive-file raw/note-x-2026-11-20.md 2>&1)"
if [ "$out" = "archive/note-x-2026-11-20.md" ] && [ -f "$B/archive/note-x-2026-11-20.md" ]; then pass "archive-file runs from the copy, and reaches slugify there"
else fail "archive-file runs from the copy, and reaches slugify there" "$out"; fi
out="$(cd "$B" && BRAIN_BACKUP_DIR="$S/backups" bash scripts/backup 2>&1)"
if ls "$S/backups"/second-brain-*_brain.tgz >/dev/null 2>&1; then pass "backup runs from the copy, and names the rethread folder"
else fail "backup runs from the copy, and names the rethread folder" "$out"; fi
# The capture check a session is sent to after a save the house rules couldn't read (#14).
FIX="$REPO/tests/fixtures/capture"
mkdir -p "$S/captures"; cp "$FIX/good/"* "$S/captures/"
out="$(cd "$B" && python3 scripts/check-captures "$S/captures" 2>&1)"; status=$?
if [ "$status" -eq 0 ] && [ -z "$out" ]; then pass "check-captures runs from the copy, and passes good captures"
else fail "check-captures runs from the copy, and passes good captures" "exit $status: $out"; fi
cp "$FIX/bad/email-missing-why-2026-11-02.md" "$B/raw/"
out="$(cd "$B" && python3 scripts/check-captures raw 2>&1)"; status=$?
if [ "$status" -eq 1 ] && grep -qF "email-missing-why-2026-11-02.md: missing why" <<<"$out"; then pass "check-captures raw names a bad capture, and fails"
else fail "check-captures raw names a bad capture, and fails" "exit $status: $out"; fi
# A file it can't read is said, and the rest are still checked.
printf '\377\376 not text\n' > "$B/raw/file-latin-2026-11-03.md"
out="$(cd "$B" && python3 scripts/check-captures raw 2>&1)"; status=$?
if [ "$status" -eq 1 ] && grep -qF "file-latin-2026-11-03.md: can't be read as UTF-8 text" <<<"$out" &&
   grep -qF "email-missing-why-2026-11-02.md: missing why" <<<"$out" && ! grep -q Traceback <<<"$out"; then
  pass "check-captures says which file it can't read, and checks the rest"
else fail "check-captures says which file it can't read, and checks the rest" "exit $status: $out"; fi
rm "$B/raw/file-latin-2026-11-03.md"
if [ ! -e "$B/scripts/__pycache__" ]; then pass "running the copy leaves nothing beside it"
else fail "running the copy leaves nothing beside it" "scripts/__pycache__ was written"; fi

# A CDPATH naming a folder with a scripts/ of its own sends no script's cd there,
# and a copy is replaced by renaming a whole file into place, so a script a
# session is running is never seen half written, and nothing is left beside it.
other="$S/other"; mkdir -p "$other/scripts"
printf 'not mine\n' > "$B/scripts/VERSION"
before="$(ls -i "$B/scripts/next-steps" | cut -d' ' -f1)"
run "$B"
after="$(ls -i "$B/scripts/next-steps" | cut -d' ' -f1)"
files() { find "$1" -maxdepth 1 -type f | wc -l; }
if [ "$before" != "$after" ] && same && [ "$(files "$B/scripts")" = "$(files "$SRC")" ]; then
  pass "a recopy renames whole files into place and leaves nothing beside them"
else fail "a recopy renames whole files into place and leaves nothing beside them" "inode $before -> $after: $(ls -A "$B/scripts" | xargs)"; fi
out="$(cd "$B" && CDPATH="$other" BRAIN_BACKUP_DIR="$S/cdpath" bash scripts/backup 2>&1)"
if ls "$S/cdpath"/second-brain-*_brain.tgz >/dev/null 2>&1; then pass "backup with a CDPATH naming another folder's scripts/ backs up this rethread folder"
else fail "backup with a CDPATH naming another folder's scripts/ backs up this rethread folder" "$out"; fi

# A fresh brain has none of the content folders, and a backup makes them, as
# bin/brain's did, so the archive move that follows filing's backup has one.
F="$S/fresh"; mkdir -p "$F"; bash "$SRC/copy-scripts" "$F" >/dev/null
(cd "$F" && python3 scripts/filing backup >/dev/null 2>&1)
if [ -d "$F/raw" ] && [ -d "$F/wiki" ] && [ -d "$F/archive" ] && [ -d "$F/sources" ]; then pass "filing's backup makes the content folders a fresh brain lacks"
else fail "filing's backup makes the content folders a fresh brain lacks" "$(ls "$F" | xargs)"; fi

# A mount that won't keep a file's owner or permissions (#26): every tool that
# sets them fails there, and the copy still leaves the plugin's bytes, VERSION
# included, and nothing beside them.
stubs="$S/stubs"; mkdir -p "$stubs"
stub() { printf '#!/bin/sh\necho "%s: Operation not permitted" >&2\nexit 1\n' "$1" > "$stubs/$1"; chmod +x "$stubs/$1"; }
for t in cp chmod chown touch; do stub "$t"; done
M="$S/mounted"; mkdir -p "$M"
out="$(PATH="$stubs:$PATH" bash "$SRC/copy-scripts" "$M" 2>&1)"; status=$?
if [ "$status" -eq 0 ] && diff -r -x __pycache__ "$SRC" "$M/scripts" >/dev/null 2>&1; then
  pass "a mount that won't keep owner or permissions gets the copy, byte for byte, and nothing beside it"
else fail "a mount that won't keep owner or permissions gets the copy, byte for byte, and nothing beside it" "exit $status: $out: $(ls -A "$M/scripts" 2>/dev/null | xargs)"; fi
case "$out" in *"copied"*"$version"*) pass "it says it copied there, and which version" ;;
  *) fail "it says it copied there, and which version" "$out" ;; esac

# A copy that fails partway fails, and leaves no temporary file behind.
stub mv
P="$S/partway"; mkdir -p "$P"
out="$(PATH="$stubs:$PATH" bash "$SRC/copy-scripts" "$P" 2>&1)"; status=$?
left="$(ls -A "$P/scripts" 2>/dev/null | xargs)"
if [ "$status" -ne 0 ] && [ -z "$left" ]; then pass "a copy that fails partway fails, and leaves no temporary file"
else fail "a copy that fails partway fails, and leaves no temporary file" "exit $status: left [$left]: $out"; fi
rm -f "$stubs/mv"

# Refused: no folder, or one that isn't there.
if bash "$SRC/copy-scripts" >/dev/null 2>&1; then fail "copy-scripts needs a rethread folder" "ran with none"
else pass "copy-scripts needs a rethread folder"; fi
if bash "$SRC/copy-scripts" "$S/nowhere" >/dev/null 2>&1; then fail "copy-scripts refuses a folder that isn't there" "it ran"
else pass "copy-scripts refuses a folder that isn't there"; fi

# --- the instructions name the copy ----------------------------------------------
# Every file a session reads that runs a curator script names scripts/<script>,
# never the bin/ or tests/ path it had before.
readers="plugins/rethread/rules README.md CLAUDE.md plugins/rethread/skills plugins/rethread/hooks skills/README.md .claude/skills"
old="$(cd "$REPO" && grep -rnE 'bin/(filing|archive-file|lessons|slugify|frontmatter\.py)|tests/(wiki|sources)\.sh' $readers 2>/dev/null |
  grep -vF 'The tests that check real content (`tests/wiki.sh`')"  # the maintainer's tests, named as such
if [ -z "$old" ]; then pass "no instruction runs a curator script from bin/ or tests/"
else fail "no instruction runs a curator script from bin/ or tests/" "$old"; fi
if grep -qF 'scripts/VERSION' "$REPO/plugins/rethread/rules/AGENTS.md" && grep -qF 'copy-scripts' "$REPO/plugins/rethread/rules/AGENTS.md"; then
  pass "AGENTS.md says where the scripts run from, and how the copy is checked"
else fail "AGENTS.md says where the scripts run from, and how the copy is checked" "no scripts/VERSION or copy-scripts in AGENTS.md"; fi
# The house rules check the copy, so a session adds no check Cowork can't run (#95).
section() { awk -v h="## $2" '$0==h{on=1;next} on&&/^## /{exit} on' "$REPO/$1"; }
case "$(section plugins/rethread/rules/AGENTS.md Scripts)" in *'the house rules are the check: add none of your own'*)
  pass "AGENTS.md Scripts says the house rules are the copy's check" ;;
  *) fail "AGENTS.md Scripts says the house rules are the copy's check" "not under '## Scripts' in AGENTS.md" ;; esac
# A Cowork session's shell on the Mac can't see the plugin's folder, which is in its cloud workspace (#151).
scripts_section="$(section plugins/rethread/rules/AGENTS.md Scripts)"
case "$scripts_section" in *"Read the plugin's stamp and files in your cloud workspace"*'never through the shell on the Mac'*)
  pass "AGENTS.md Scripts says where a Cowork session reads the plugin's stamp" ;;
  *) fail "AGENTS.md Scripts says where a Cowork session reads the plugin's stamp" "not under '## Scripts' in AGENTS.md" ;; esac
case "$scripts_section" in *"If you can't read the plugin's stamp there"*"or can't write the copy"*'run no script in this session, and tell the owner why'*)
  pass "a session that can't read the plugin's stamp runs no script, and says why" ;;
  *) fail "a session that can't read the plugin's stamp runs no script, and says why" "not under '## Scripts' in AGENTS.md" ;; esac
case "$(section plugins/rethread/rules/AGENTS.md 'Writing entries')" in *"or one *Scripts* above says runs none"*)
  pass "Writing entries' no-scripts path covers a session Scripts says runs none" ;;
  *) fail "Writing entries' no-scripts path covers a session Scripts says runs none" "not under '## Writing entries' in AGENTS.md" ;; esac
# A session that can't write says why, and that what it would keep is only in the conversation (#16).
case "$(section plugins/rethread/rules/AGENTS.md 'Writing entries')" in *"tell the owner that you can't run the scripts, so it isn't kept: it is still in this conversation."*)
  pass "a skipped write tells the owner it can't run the scripts" ;;
  *) fail "a skipped write tells the owner it can't run the scripts" "not under '## Writing entries' in AGENTS.md" ;; esac
case "$(section plugins/rethread/rules/AGENTS.md 'For the curator')" in *'an exit status of 0, or output that says so'*'whose result you didn'"'"'t see, is unknown'*'never report it as passed'*)
  pass "a check is passed only by its result, and one unrun or unseen is never reported as passed" ;;
  *) fail "a check is passed only by its result, and one unrun or unseen is never reported as passed" "not under '## For the curator' in AGENTS.md" ;; esac
if grep -qxF '/scripts/' "$REPO/.gitignore"; then pass "the copy is gitignored"
else fail "the copy is gitignored" "no /scripts/ line in .gitignore"; fi

echo
[ "$fails" -eq 0 ] && { echo "all passed"; exit 0; } || { echo "$fails failed"; exit 1; }
