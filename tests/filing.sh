#!/usr/bin/env bash
# Checks bin/filing, the helper a session uses to file what is waiting (#39):
# waiting conclusions and learnings (#59) come out oldest first, then in the order
# they were saved; one filing runs at a time and a second refuses, naming who holds it and
# since when; a lock left by a run that died expires; a run that left its
# conclusion in raw/ reads as failed; and every filing's backup lands inside the
# brain, where both apps can reach it, without nesting earlier ones.
#
#   tests/filing.sh
set -uo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
fails=0
pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n     %s\n' "$1" "$2"; fails=$((fails+1)); }
# says <label> <text> <fixed string>; lacks <file> <label> <fixed string>
says() { case "$2" in *"$3"*) pass "$1" ;; *) fail "$1" "missing: $3" ;; esac; }
lacks() { if grep -qF -- "$3" "$REPO/$1"; then fail "$2" "still in $1: $3"; else pass "$2"; fi; }

# A scratch brain, so the real raw/ and lock are never touched.
S="$(mktemp -d)"
trap 'rm -rf "$S"' EXIT
B="$S/brain"
mkdir -p "$B/raw" "$B/wiki"
# The scripts run from the brain folder's copy of the plugin's (#121).
bash "$REPO/plugins/second-brain/scripts/copy-scripts" "$B" >/dev/null
F="$B/scripts/filing"

note() {  # name, decided date, saved time (touch -t form)
  printf -- '---\ntitle: "%s"\ndate: %s\nsource: cowork-conversation\nproject: intake\n---\n\nbody\n' \
    "$1" "$2" > "$B/raw/$1"
  touch -t "$3" "$B/raw/$1"
}
# Saved out of decided order, and two decided the same day saved in reverse
# name order, so neither the name nor the save time alone gives the right answer.
note note-later-decision-2026-11-20.md 2026-11-20 202611200900
note note-same-day-saved-second-2026-11-18.md 2026-11-18 202611221000
note note-same-day-saved-first-2026-11-18.md 2026-11-18 202611220900
note note-earliest-2026-11-10.md 2026-11-10 202611230900
printf 'a source\n' > "$B/raw/email-renewal-terms-2026-11-22.md"
# A learning waits with them, in the order it was kept. Its source said it long
# before any of these, and that date must not move it up.
printf -- '---\ntitle: "x"\ndate: 2026-11-18\nsaid: 2026-10-01\nfrom: "Jo, in a video"\nsource: learning\n---\n\nbody\n' \
  > "$B/raw/learning-kept-between-2026-11-18.md"
touch -t 202611220930 "$B/raw/learning-kept-between-2026-11-18.md"

# --- waiting: every conclusion, in filing order --------------------------------
want="raw/note-earliest-2026-11-10.md
raw/note-same-day-saved-first-2026-11-18.md
raw/learning-kept-between-2026-11-18.md
raw/note-same-day-saved-second-2026-11-18.md
raw/note-later-decision-2026-11-20.md"
got="$("$F" waiting 2>&1)"; rc=$?
if [ "$rc" -eq 0 ] && [ "$got" = "$want" ]; then
  pass "waiting lists conclusions and learnings oldest first, same-day ones in save order"
else fail "waiting lists conclusions and learnings oldest first, same-day ones in save order" "exit $rc, got:
$got"; fi
case "$got" in *email-*) fail "waiting lists no source" "$got" ;; *) pass "waiting lists no source" ;; esac
if (cd "$S" && "$F" waiting) | grep -qx "raw/note-earliest-2026-11-10.md"; then
  pass "waiting works from any directory"
else fail "waiting works from any directory" "run from $S"; fi

# A conclusion with no date: line still waits, and goes last rather than vanishing.
printf 'no header\n' > "$B/raw/note-undated-2026-11-01.md"
if [ "$("$F" waiting | tail -1)" = "raw/note-undated-2026-11-01.md" ]; then
  pass "an undated conclusion still waits, filed last"
else fail "an undated conclusion still waits, filed last" "$("$F" waiting | xargs)"; fi
rm "$B/raw/note-undated-2026-11-01.md"

empty="$(mktemp -d)"; bash "$REPO/plugins/second-brain/scripts/copy-scripts" "$empty" >/dev/null
out="$("$empty/scripts/filing" waiting 2>&1)"; rc=$?
if [ "$rc" -eq 0 ] && [ -z "$out" ]; then pass "waiting with nothing waiting prints nothing"
else fail "waiting with nothing waiting prints nothing" "exit $rc: $out"; fi
rm -rf "$empty"

# --- lock: one filing at a time -------------------------------------------------
# A lock file is .filing.lock.<number>, released by a marker beside it; only the
# highest number counts.
ago() { date -u -v-"$1"M +%Y-%m-%dT%H:%M:%SZ 2>/dev/null || date -u -d "$1 minutes ago" +%Y-%m-%dT%H:%M:%SZ; }
held_by() { printf 'who: %s\nsince: %s\n' "$2" "$3" > "$B/.filing.lock.$1"; }  # number, who, since
spent() {  # number, touch -t time or nothing
  held_by "$1" "someone done" "$(ago 60)"; : > "$B/.filing.lock.$1.released"
  [ -z "${2:-}" ] || touch -t "$2" "$B/.filing.lock.$1" "$B/.filing.lock.$1.released"
}
no_lock() { rm -f "$B"/.filing.lock*; }
locks() { (cd "$B" && ls -d .filing.lock* 2>/dev/null | xargs); }
# takes <label> <who>; refused <label> <who>: what lock does now, kept in $out
takes() { out="$("$F" lock "$2" 2>&1)"; rc=$?
  if [ "$rc" -eq 0 ]; then pass "$1"; else fail "$1" "exit $rc: $out"; fi; }
refused() { out="$("$F" lock "$2" 2>&1)"; rc=$?
  if [ "$rc" -ne 0 ]; then pass "$1"; else fail "$1" "exit 0: $out"; fi; }

takes "lock is taken when nobody holds it" "Cowork, Intake"
if [ -n "$(locks)" ]; then pass "the lock lives in the brain folder"
else fail "the lock lives in the brain folder" "no $B/.filing.lock*"; fi
case "$(ls -A "$B/raw" | xargs)" in *lock*) fail "the lock is not in raw/" "$(ls -A "$B/raw")" ;; *) pass "the lock is not in raw/" ;; esac

refused "a second filing refuses while one is running" "Claude Code, maintainer"
says "the refusal says who started the running one" "$out" "Cowork, Intake"
says "the refusal says when it was started" "$out" "$(date -u +%Y-%m-%d)"

"$F" unlock "Claude Code, maintainer" >/dev/null 2>&1 \
  && fail "unlock refuses to release someone else's lock" "it released it" \
  || pass "unlock refuses to release someone else's lock"
out="$("$F" unlock "Cowork, Intake" 2>&1)"; rc=$?
says "unlock releases the holder's own lock" "$rc $out" "0 filing lock released"
"$F" unlock "Cowork, Intake" >/dev/null 2>&1 && pass "unlock with no lock held is harmless" \
  || fail "unlock with no lock held is harmless" "non-zero exit"
"$F" backup >/dev/null 2>&1
takes "a released lock is taken at once, even after a backup" "Claude Code, maintainer"
no_lock; rm -rf "$B/backups"

# A long run keeps its lock: each backup re-stamps it, so it never looks abandoned.
old="$(ago 29)"
held_by 4 "Cowork, Intake" "$old"
"$F" backup >/dev/null 2>&1
if grep -qF "Cowork, Intake" "$B/.filing.lock.4" && ! grep -qF "$old" "$B/.filing.lock.4"; then
  pass "a backup during a run re-stamps the lock, keeping its holder"
else fail "a backup during a run re-stamps the lock, keeping its holder" "$(cat "$B/.filing.lock.4")"; fi
snapshot="$(ls -d "$B"/backups/* | sort | tail -1)"
if grep -q '\.filing\.lock' <<<"$(tar -tzf "$snapshot")"; then
  fail "a backup leaves the lock out" "lock in the snapshot"
else pass "a backup leaves the lock out"; fi
mkdir "$S/restored"; tar -xzf "$snapshot" -C "$S/restored"
"$S/restored/brain/scripts/filing" lock "after a restore" >/dev/null 2>&1 \
  && pass "a restored backup blocks no filing" || fail "a restored backup blocks no filing" "lock refused"
rm -rf "$B/backups" "$S/restored"; no_lock

# A run that died leaves its lock behind; past the limit it no longer counts.
held_by 4 "a session that died" "$(ago 31)"
takes "a lock older than the limit is taken over" "Claude Code, maintainer"
says "taking over says whose lock it was" "$out" "a session that died"
refused "a lock taken over holds like any other" "someone else"
says "and it is its new holder's" "$out" "Claude Code, maintainer"
"$F" unlock "a session that died" >/dev/null 2>&1 \
  && fail "the holder it was taken from can't release it" "it released it" \
  || pass "the holder it was taken from can't release it"
no_lock

held_by 4 "a slow session" "$(ago 29)"
refused "a lock inside the limit still holds" "someone else"
no_lock
# Its holder is written just after the file is made, so a lock nobody can read
# yet is one somebody just took.
: > "$B/.filing.lock.4"
refused "a lock not yet written counts as just taken" "someone else"
touch -t 202601010000 "$B/.filing.lock.4"
takes "an unreadable lock past the limit counts as abandoned" "someone else"
no_lock
"$F" lock "" >/dev/null 2>&1 && fail "lock needs to be told who is filing" "taken with no name" \
  || pass "lock needs to be told who is filing"
spent 9; held_by 10 "tenth" "$(ago 1)"
refused "the highest number counts, not the last by name" "someone else"
says "the tenth lock is the one held" "$out" "tenth"
no_lock

# Spent lock files are cleared where deleting is allowed, once they are too old
# for any session to be working from a listing that held them.
spent 3 202601010000; spent 4
takes "lock is taken beside spent lock files" "Claude Code, maintainer"
case " $(locks) " in *" .filing.lock.3"*) fail "spent lock files over a day old are cleared" "$(locks)" ;;
  *) pass "spent lock files over a day old are cleared" ;; esac
case " $(locks) " in *" .filing.lock.4 .filing.lock.4.released "*) pass "younger ones are kept" ;;
  *) fail "younger ones are kept" "$(locks)" ;; esac
no_lock
# The one just before stays however old: a listing that misses the lock just taken
# still shows it, and so can't start the numbers over.
spent 4 202601010000
takes "lock is taken after an old one" "Claude Code, maintainer"
case " $(locks) " in *" .filing.lock.4 .filing.lock.4.released "*) pass "the lock before this one is kept, however old" ;;
  *) fail "the lock before this one is kept, however old" "$(locks)" ;; esac
no_lock

# --- the lock where deleting isn't allowed ----------------------------------------
# A Cowork session can create and rename on the Mac but not delete (#57), and a
# rename over an existing file deletes it. Python loads this before the helper.
mkdir "$S/nodelete"
cat > "$S/nodelete/sitecustomize.py" <<'PY'
import os, sys
def refuse(event, args):
    if event in ("os.remove", "os.rmdir") or (event == "os.rename" and os.path.lexists(args[1])):
        raise PermissionError(1, "Operation not permitted")
sys.addaudithook(refuse)
PY
cowork() { PYTHONPATH="$S/nodelete" "$@"; }
cowork takes "Cowork takes the lock" "Cowork, Intake"
out="$(cowork "$F" unlock "Cowork, Intake" 2>&1)"; rc=$?
says "Cowork releases it without deleting" "$rc $out" "0 filing lock released"
takes "Claude Code takes it at once after Cowork's release" "Claude Code, maintainer"
cowork refused "Cowork is refused while Claude Code holds it" "Cowork, Intake"
says "and told who does" "$out" "started by Claude Code, maintainer"
"$F" unlock "Claude Code, maintainer" >/dev/null 2>&1
cowork takes "Cowork takes it at once after Claude Code's release" "Cowork, Intake"
cowork "$F" unlock "Cowork, Intake" >/dev/null
cowork takes "Cowork takes it again after its own release" "Cowork, Intake"
no_lock
held_by 4 "a session that died" "$(ago 31)"
cowork takes "Cowork takes over an expired lock without deleting" "Cowork, Intake"
no_lock
spent 3 202601010000; spent 4
cowork takes "Cowork takes the lock beside spent lock files it can't clear" "Cowork, Intake"
[ "$out" = "filing lock taken by Cowork, Intake" ] && [ -e "$B/.filing.lock.3" ] \
  && pass "and leaves them without a word" || fail "and leaves them without a word" "$out; $(locks)"
no_lock

# --- two sessions at once ----------------------------------------------------------
# Just as one session is about to change a lock file in any way (or, with CUT_IN=read,
# to read one), another gets in first.
mkdir "$S/rival"
cat > "$S/rival/sitecustomize.py" <<'PY'
import os, subprocess, sys
done = False
def cut_in(event, args):
    global done
    if done:
        return
    if event not in ("open", "os.remove", "os.rename", "os.link", "os.mkdir"):
        return
    if not any(".filing.lock" in str(arg) for arg in args):
        return
    if event == "open" and os.environ.get("CUT_IN") != "read" and not args[2] & (os.O_WRONLY | os.O_RDWR):
        return
    done = True
    env = {k: v for k, v in os.environ.items() if k != "PYTHONPATH"}
    subprocess.call(["bash", "-c", os.environ["RIVAL"]], env=env)
sys.addaudithook(cut_in)
PY
never() { :; }
released() { "$F" lock "earlier" >/dev/null; "$F" unlock "earlier" >/dev/null; }
expired() { held_by 4 "a session that died" "$(ago 31)"; }
days-old() { spent 3 202601010000; expired; touch -t 202601010000 "$B/.filing.lock.4"; }
export F
for state in never released expired days-old; do
  # A lock that came and went in between doesn't make it the slow one's turn.
  no_lock; "$state"
  RIVAL='"$F" lock quick && "$F" unlock quick && "$F" lock rival' PYTHONPATH="$S/rival" \
    refused "a session beaten to the lock is refused ($state)" "slow"
  says "and told who won ($state)" "$out" "started by rival just now"
  "$F" unlock rival >/dev/null 2>&1 && pass "the lock stays with the one that won ($state)" \
    || fail "the lock stays with the one that won ($state)" "$(locks)"
  # And a crowd: one winner, whoever it is.
  no_lock; "$state"; rm -f "$S"/won.*
  for i in 1 2 3 4 5 6 7 8; do ( "$F" lock "session $i" >/dev/null 2>&1 && : > "$S/won.$i" ) & done; wait
  n="$(ls "$S"/won.* 2>/dev/null | wc -l | tr -d ' ')"
  [ "$n" = 1 ] && pass "of eight sessions at once, one gets the lock ($state)" \
    || fail "of eight sessions at once, one gets the lock ($state)" "$n got it: $(locks)"
done
# The lock it listed is cleared away before it can be read.
no_lock; days-old
CUT_IN=read RIVAL='"$F" lock quick && "$F" unlock quick && "$F" lock rival' PYTHONPATH="$S/rival" \
  refused "a session whose listed lock is gone is refused" "slow"
says "and told who won, though it was gone" "$out" "started by rival just now"
no_lock

# --- filed: a run failed if its conclusion is still waiting --------------------
"$F" filed raw/note-earliest-2026-11-10.md >/dev/null 2>&1 \
  && fail "a conclusion still in raw/ reads as not filed" "exit 0" \
  || pass "a conclusion still in raw/ reads as not filed"
mkdir -p "$B/archive"; mv "$B/raw/note-earliest-2026-11-10.md" "$B/archive/"
"$F" filed raw/note-earliest-2026-11-10.md >/dev/null 2>&1 \
  && pass "a conclusion gone from raw/ reads as filed" \
  || fail "a conclusion gone from raw/ reads as filed" "non-zero exit"
"$F" filed note-earliest-2026-11-10.md >/dev/null 2>&1 \
  && pass "filed takes the bare name too" || fail "filed takes the bare name too" "non-zero exit"

# --- backup: inside the brain, never nesting --------------------------------------
echo x > "$B/OWNER.md"
out="$("$F" backup 2>&1)"; rc=$?
n="$(ls "$B/backups" 2>/dev/null | wc -l | tr -d ' ')"
if [ "$rc" -eq 0 ] && [ "$n" = 1 ]; then pass "backup writes one snapshot to backups/ in the brain"
else fail "backup writes one snapshot to backups/ in the brain" "exit $rc, $n files: $out"; fi
"$F" backup >/dev/null 2>&1
second="$(ls "$B/backups" | sort | tail -1)"
if grep -q '/backups/' <<<"$(tar -tzf "$B/backups/$second")"; then
  fail "a backup does not hold earlier backups" "found backups/ inside $second"
else pass "a backup does not hold earlier backups"; fi
if grep -q 'raw/note-later-decision-2026-11-20.md' <<<"$(tar -tzf "$B/backups/$second")"; then
  pass "a backup holds raw/"
else fail "a backup holds raw/" "raw/ missing from $second"; fi
if grep -q '/OWNER\.md$' <<<"$(tar -tzf "$B/backups/$second")"; then pass "a backup holds the owner's file (#89)"
else fail "a backup holds the owner's file (#89)" "OWNER.md missing from $second"; fi
n="$(ls "$B/backups" | wc -l | tr -d ' ')"
[ "$n" = 2 ] && pass "two backups in the same second are both kept" \
  || fail "two backups in the same second are both kept" "$n files: $(ls "$B/backups" | xargs)"

# --- backup: its name says which brain's folder it came from (#94) ----------------
# Both ways of taking one, for a folder called anything the filesystem allows: each
# backup's name carries the folder's as it is, and it restores the folder; a filing's
# holds no earlier one. Some of these names are an option, an archive, a drive
# letter or a pattern to tar, and one is hidden.
for folder in brain 'my brain' ' two  spaces ' -dash -Cdash @at a:b '[a]b' 'st*r?' 'back\tslash' '^caret$' \
              .hidden 'café 🧠' "q'u\"o" '$HOME' '{a,b}' '#h' '!x' '~t' '%s' '--exclude=raw' 'a;b&c' $'new\nline'; do
  N="$(mktemp -d "$S/named.XXXXXX")"; A="$N/$folder"
  mkdir -p "$A/raw" "$N/owner"
  cp -R "$B/scripts" "$A/scripts"
  echo kept > "$A/raw/x"
  why=""
  { "$A/scripts/filing" backup && "$A/scripts/filing" backup &&
    BRAIN_BACKUP_DIR="$N/owner" bash "$A/scripts/backup"; } >/dev/null 2>"$N/err" || why="a backup failed"
  taken=0
  for f in "$A"/backups/* "$N"/owner/*; do
    [ -f "$f" ] || continue
    taken=$((taken+1)); name="${f##*/}"
    case "$name" in second-brain-????-??-??-??????_"$folder".tgz|second-brain-????-??-??-??????-?_"$folder".tgz) ;;
      *) why="${why:-its name is $name}" ;; esac
    rm -rf "$N/out"; mkdir "$N/out"
    tar -xzf "$f" -C "$N/out" 2>>"$N/err" || why="${why:-$name does not unpack}"
    [ "$(cat "$N/out/$folder/raw/x" 2>/dev/null)" = kept ] || why="${why:-$name does not restore the folder}"
    case "$f" in "$A"/*) [ ! -e "$N/out/$folder/backups" ] || why="${why:-$name holds earlier backups}" ;; esac
  done
  [ "$taken" = 3 ] || why="${why:-$taken of 3 backups were kept}"
  [ ! -s "$N/err" ] || why="${why:-tar complained}"
  if [ -z "$why" ]; then pass "a brain in a folder called '$folder' gets backups that say so, and restore"
  else fail "a brain in a folder called '$folder' gets backups that say so, and restore" "$why: $(cat "$N/err")"; fi
done

# Reached by a link, a brain is still backed up, under its folder's own name.
ln -s "$B" "$S/link"; mkdir "$S/linked"
BRAIN_BACKUP_DIR="$S/linked" bash "$S/link/scripts/backup" >/dev/null 2>&1
f="$(ls "$S/linked")"
case "$f" in *_brain.tgz) pass "a brain reached by a link is backed up under its folder's own name" ;;
  *) fail "a brain reached by a link is backed up under its folder's own name" "named: $f" ;; esac
if grep -q '/OWNER\.md$' <<<"$(tar -tzf "$S/linked/$f" 2>/dev/null)"; then pass "and that backup holds the brain, not the link"
else fail "and that backup holds the brain, not the link" "$(tar -tzf "$S/linked/$f" 2>&1 | head -3)"; fi

# Earlier backups keep their names and their bytes, and one listing finds old and new.
mkdir "$S/both"
olds="second-brain-2026-11-04-0740 second-brain-2026-11-20-090000 second-brain-2026-11-20-090000-2"
for old in $olds; do
  echo "$old" > "$S/both/$old.tgz"
done
BRAIN_BACKUP_DIR="$S/both" bash "$B/scripts/backup" >/dev/null 2>&1
same=yes
for old in $olds; do
  [ "$(cat "$S/both/$old.tgz" 2>/dev/null)" = "$old" ] || same="$old changed"
done
[ "$same" = yes ] && pass "a backup leaves earlier ones as they were" || fail "a backup leaves earlier ones as they were" "$same"
n="$(ls "$S"/both/second-brain-*.tgz | wc -l | tr -d ' ')"
[ "$n" = 4 ] && pass "what looked for backups finds old and new" \
  || fail "what looked for backups finds old and new" "$n of 4: $(ls "$S/both" | xargs)"

# Two in one second: the second is numbered before the _, so the number is never
# read as part of the folder's name. The clock is held so that they do collide.
mkdir "$S/clock" "$S/second"; printf '#!/bin/sh\necho 2026-11-20-090000\n' > "$S/clock/date"; chmod +x "$S/clock/date"
for i in 1 2; do PATH="$S/clock:$PATH" BRAIN_BACKUP_DIR="$S/second" bash "$B/scripts/backup" >/dev/null 2>&1; done
want="second-brain-2026-11-20-090000-2_brain.tgz second-brain-2026-11-20-090000_brain.tgz"
got="$(cd "$S/second" && LC_ALL=C ls | xargs)"
[ "$got" = "$want" ] && pass "a second backup in one second is numbered, with the folder's name whole" \
  || fail "a second backup in one second is numbered, with the folder's name whole" "got: $got"

# --- the shared instructions: who files, and how ------------------------------
# One rule, in AGENTS.md, which every role reads first (CLAUDE.md and each
# project's Instructions line say so).
section="$(sed -n '/^## Filing$/,/^## /p' "$REPO/AGENTS.md")"
[ -n "$section" ] && pass "AGENTS.md has a Filing section" \
  || fail "AGENTS.md has a Filing section" "no '## Filing'"
for w in 'scripts/filing waiting' 'scripts/filing lock' 'scripts/filing backup' 'scripts/filing filed' \
         'scripts/filing unlock "' 'scripts/check-wiki' 'prompts/translate.md' 'oldest first' 'At the start of every session' \
         'curator' 'maintainer' 'stop' 'still waiting' 'raw/learning-*.md' 'learning'; do
  says "Filing says: $w" "$section" "$w"
done
# In the brain's repository, the brain folder is the one bin/brain where names,
# which only the maintainer's instructions say (#162).
rule="$(grep -F '**Where a shared rule says the brain folder,**' "$REPO/CLAUDE.md")"
for w in 'bin/brain where' 'scripts/filing waiting' 'copy-scripts'; do
  says "CLAUDE.md says, in the repository: $w" "$rule" "$w"
done
for role in '| **Curator**' '| **Maintainer**'; do
  says "the roles table says the ${role#| } files" "$(grep -F -- "$role" "$REPO/AGENTS.md")" filing
done
# The wiki changes by filing, and what is filed is a conclusion or a learning (#59).
stale="$(git -C "$REPO" grep -nE 'only by filing a saved conclusion|Filing conclusions' -- . ':!tests/*.sh')"
[ -z "$stale" ] && pass "no instruction says only a conclusion is filed" \
  || fail "no instruction says only a conclusion is filed" "$(cut -d: -f1,2 <<<"$stale" | xargs)"
kept="$(grep -F '**Saving a conclusion or a learning:**' "$REPO/CLAUDE.md")"
says "the maintainer saves either one only on the owner's yes" "$kept" "only if they say yes"
says "the curator's inbox rule covers a learning" "$(grep -F 'raw/ is the only inbox.' "$REPO/AGENTS.md")" "learning they agree to keep"
lacks CLAUDE.md "the maintainer's conclusion rule no longer leaves filing to translate" "translate does the rest"
stale="$(git -C "$REPO" grep -nF 'bin/brain translate' -- . ':!tests/*.sh')"
[ -z "$stale" ] && pass "no instruction sends the owner to bin/brain translate" \
  || fail "no instruction sends the owner to bin/brain translate" "$(cut -d: -f1,2 <<<"$stale" | xargs)"

# --- the owner says yes to the change before it is written (#4) ---------------
# Every route that files proposes first, before the lock, and writes only what the
# owner said yes to. A no leaves the item waiting, and holds back what overlaps it.
for w in 'proposed change' "until the owner says yes to its proposed change" 'Propose, before the lock' \
         "translate's *Propose*" "translate's *Write*" 'held back' 'Nothing is proposed again in this session' \
         'still saved and waiting' 'show no proposed change' "showing each one's proposed change" \
         'start again from proposing'; do
  says "Filing says: $w" "$section" "$w"
done
lacks AGENTS.md "the yes to saving is no longer the yes to filing" "The owner's yes to saving either one is their request for filing too"
says "a ticket's record is filed only on the owner's yes to its change" \
  "$(sed -n '/^## Tickets in other repos$/,/^## /p' "$REPO/AGENTS.md")" "its filing waits for the owner's yes to its proposed change"
says "save files only after the yes to the proposed change" \
  "$(cat "$REPO/plugins/second-brain/skills/save/SKILL.md")" "said yes to its proposed change"
says "curate's session-start offer shows the proposed change" \
  "$(cat "$REPO/plugins/second-brain/skills/curate/SKILL.md")" "proposed change"
says "Intake's feed files only after the yes to the proposed change" "$(cat "$REPO/INTAKE.md")" "proposed change"
says "README's filing step waits on the owner's yes" "$(cat "$REPO/README.md")" "proposed change"
says "the maintainer files a saved item only after the yes to its change" "$kept" "proposed change"

"$F" bogus >/dev/null 2>&1 && fail "an unknown command is refused" "exit 0" \
  || pass "an unknown command is refused"

[ "$fails" -eq 0 ] || { printf '\n%d failed\n' "$fails"; exit 1; }
printf '\nall passed\n'
