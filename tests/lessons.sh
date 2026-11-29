#!/usr/bin/env bash
# Checks that a lesson counts the next time its skill runs (#63): it waits in
# lessons/<skill>/ until it is folded into that skill, scripts/lessons lists what is
# waiting and stamps what was folded, and every skill rethread owns reads what
# waits for it, or says it couldn't. tests/discuss-close.sh checks close's list,
# and tests/content.sh that git never holds a lesson.
#
#   tests/lessons.sh
set -uo pipefail
shopt -s nullglob  # skills/ may hold no master

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PLUGIN=plugins/rethread/skills
fails=0
pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n     %s\n' "$1" "$2"; fails=$((fails+1)); }
section() { awk -v h="## $2" '$0==h{on=1;next} on&&/^## /{exit} on' "$REPO/$1" 2>/dev/null; }
under() { # under <file> <label> <heading> <fixed string>
  if grep -qF -- "$4" <<<"$(section "$1" "$3")"; then pass "$2"
  else fail "$2" "not under '## $3' in $1: $4"; fi
}
is() { # is <label> <expected> <actual>
  if [ "$2" = "$3" ]; then pass "$1"; else fail "$1" "expected: $2
     got: $3"; fi
}

# --- scripts/lessons, in a throwaway brain's copy of the plugin's scripts --------
B="$(mktemp -d)"
trap 'rm -rf "$B"' EXIT
bash "$REPO/plugins/rethread/scripts/copy-scripts" "$B" >/dev/null
run() { out="$(python3 "$B/scripts/lessons" "$@" 2>&1)"; status=$?; }
lesson() { # lesson <skill> <name> <date>
  mkdir -p "$B/lessons/$1"
  printf -- '---\ntitle: "%s"\ndate: %s\n---\n\nDo it this way.\n' "$2" "$3" > "$B/lessons/$1/$2-$3.md"
}

run waiting
[ "$status" -eq 0 ] && pass "no lessons/ is not a failure" || fail "no lessons/ is not a failure" "exit $status: $out"
case "$out" in *"isn't the rethread folder"*) pass "no lessons/ is never said as none waiting" ;;
  *) fail "no lessons/ is never said as none waiting" "$out" ;; esac
under AGENTS.md "a skill with no lessons/<skill>/ has none waiting, and says nothing of it (#95)" Lessons \
  'No `lessons/<skill>/` means none waiting, as on a new brain: say nothing of it, and never report it as a failure.'
# An owner with only the plugin has no repository to be told about (#95).
case "$out" in *repositor*) fail "no lessons/ speaks to an owner with no clone" "$out" ;;
  *) pass "no lessons/ speaks to an owner with no clone" ;; esac

lesson video script-first 2026-11-12
lesson video fit-the-music 2026-11-10
lesson save ask-once 2026-11-13
run waiting
is "waiting lists every skill's lessons, oldest first within a skill" \
"lessons/save/ask-once-2026-11-13.md
lessons/video/fit-the-music-2026-11-10.md
lessons/video/script-first-2026-11-12.md" "$out"
run waiting video
is "waiting lists one skill's" \
"lessons/video/fit-the-music-2026-11-10.md
lessons/video/script-first-2026-11-12.md" "$out"
run waiting never-run
is "a skill with none lists none" "0:" "$status:$out"
run waiting rethread:save
is "a skill is found by the name it runs under in a plugin" "lessons/save/ask-once-2026-11-13.md" "$out"
for bad in "../raw" ".." "a/b" ""; do
  run waiting "$bad"
  is "a name that is no skill's finds nothing: '$bad'" "0:" "$status:$out"
done

# The later of two lessons wins, so two kept the same day go by when they were saved.
lesson tie b-first 2026-11-14; touch -t 202611140900 "$B/lessons/tie/b-first-2026-11-14.md"
lesson tie a-second 2026-11-14
run waiting tie
is "two from one day are listed as they were saved" \
"lessons/tie/b-first-2026-11-14.md
lessons/tie/a-second-2026-11-14.md" "$out"

before="$(cat "$B/lessons/video/fit-the-music-2026-11-10.md")"
run folded lessons/video/fit-the-music-2026-11-10.md
[ "$status" -eq 0 ] && pass "a lesson can be marked folded" || fail "a lesson can be marked folded" "$out"
run waiting video
is "a folded lesson stops being listed" "lessons/video/script-first-2026-11-12.md" "$out"
after="$(cat "$B/lessons/video/fit-the-music-2026-11-10.md")"
is "folding adds one line, today's, and changes nothing else" \
  "folded: $(date +%Y-%m-%d)|$before" \
  "$(grep '^folded: ' <<<"$after")|$(grep -v '^folded: ' <<<"$after")"
run folded lessons/video/fit-the-music-2026-11-10.md
[ "$status" -ne 0 ] && pass "a lesson is folded once" || fail "a lesson is folded once" "$out"

mkdir -p "$B/raw"; printf -- '---\ntitle: x\n---\n' > "$B/raw/note-x-2026-11-10.md"
ln -s ../../raw/note-x-2026-11-10.md "$B/lessons/video/linked-2026-11-10.md"
for f in raw/note-x-2026-11-10.md lessons/video/../../raw/note-x-2026-11-10.md lessons/video/linked-2026-11-10.md lessons/video/absent-2026-11-10.md; do
  run folded "$f"
  [ "$status" -ne 0 ] && pass "only a lesson can be folded, not $f" || fail "only a lesson can be folded, not $f" "$out"
done
grep -q folded "$B/raw/note-x-2026-11-10.md" && fail "a refused fold changes nothing" "raw file was stamped" || pass "a refused fold changes nothing"

# A header nobody can read is still a lesson the owner kept: it must not drop out of sight.
printf 'no header\n' > "$B/lessons/save/broken-2026-11-14.md"
run waiting save
is "a lesson with a broken header still waits" \
"lessons/save/ask-once-2026-11-13.md
lessons/save/broken-2026-11-14.md" "$out"
run folded lessons/save/broken-2026-11-14.md
[ "$status" -ne 0 ] && pass "a broken header isn't stamped" || fail "a broken header isn't stamped" "$out"
# Stamping rewrites the file, so one it can't read exactly is left alone.
printf -- '---\ntitle: x\ndate: 2026-11-15\n---\n\ncaf\351\n' > "$B/lessons/save/not-utf8-2026-11-15.md"
before="$(cksum < "$B/lessons/save/not-utf8-2026-11-15.md")"
run folded lessons/save/not-utf8-2026-11-15.md
is "a lesson that isn't UTF-8 is refused, unchanged" "1|$before" "$status|$(cksum < "$B/lessons/save/not-utf8-2026-11-15.md")"
run waiting save
case "$out" in *not-utf8*) pass "a lesson that isn't UTF-8 still waits" ;; *) fail "a lesson that isn't UTF-8 still waits" "$out" ;; esac
run bogus
[ "$status" -ne 0 ] && pass "an unknown command fails" || fail "an unknown command fails" "$out"

# --- saving one --------------------------------------------------------------------
S=$PLUGIN/save/SKILL.md
L="A lesson from the work"
under "$S" "save writes a lesson only on a yes" "$L" "only if the owner says yes"
under "$S" "a lesson goes into its skill's folder" "$L" 'lessons/<skill>/<slug>-<date>.md'
under "$S" "a lesson carries no client, personal or project details" "$L" "No client, personal or project details"
under "$S" "a lesson is not filed" "$L" "never filed"
# A lesson is kept only in words the owner has seen and said yes to (#148).
under "$S" "the owner sees a lesson's exact text before it is written" "$L" "show the owner its exact text"
under "$S" "asking to keep one is not the yes to its words" "$L" "is not a yes to its words"
under "$S" "at close the list is where its text was seen" "$L" "the list item is where they saw it"
under "$S" "a lesson says no more than the owner said or agreed to" "$L" "no more than the owner said or agreed to"
under "$S" "an addition is offered on its own, for its own yes" "$L" "offer it separately, as a lesson of its own, for its own yes"

# --- every skill rethread owns reads what waits for it, or says it couldn't ----------
for f in "$REPO"/plugins/rethread/skills/*/SKILL.md "$REPO"/add-ons/*/skills/*/SKILL.md "$REPO"/skills/*/SKILL.md; do
  rel="${f#"$REPO"/}"; name="$(basename "$(dirname "$f")")"
  under "$rel" "$name reads the lessons waiting for it" "Lessons" "lessons/$name/"
  under "$rel" "$name: the lesson wins" "Lessons" "the lesson wins"
  under "$rel" "$name: a folded one is already in the skill" "Lessons" 'no `folded:` line'
  under "$rel" "$name says when it couldn't read them" "Lessons" "I may be missing recent lessons for this skill."
done
if grep -qF 'lessons waiting for `distill`' "$REPO/prompts/distill.md"; then pass "distilling follows its lessons, at close as by /distill"
else fail "distilling follows its lessons, at close as by /distill" "not in prompts/distill.md"; fi
under "$S" "with no reach, save's settled words make room for that line" "Reach" "*Lessons*"

# --- every role's rules, in one place --------------------------------------------------
A=AGENTS.md
under $A "a session follows every lesson waiting for a skill it runs" "Lessons" 'lessons/<skill>/'
under $A "it holds for a skill the rethread folder doesn't own" "Lessons" "any skill"
under $A "the lesson wins" "Lessons" "the lesson wins"
under $A "with no reach, the session says so" "Lessons" "I may be missing recent lessons for this skill."
under $A "a lesson is never filed in the wiki or under Decisions" "Lessons" "never filed"
under $A "a lesson stays out of what git tracks" "Hard Rules" '`/lessons`'

# --- a curator folds an owner's lessons for one skill, on request (#124) ----------------
F="$(section AGENTS.md Lessons | awk '/^\*\*Folding a skill.s lessons into one/{on=1} on')"
fold() { # fold <label> <fixed string>
  if grep -qF -- "$2" <<<"$F"; then pass "$1"; else fail "$1" "not in AGENTS.md *Folding a skill's lessons into one*: $2"; fi
}
fold "a curator folds only when the owner asks" "only when the owner asks"
fold "a fold is for the one skill the owner names" "the one skill they name"
fold "a fold reads every lesson waiting for that skill" 'scripts/lessons waiting <skill>'
fold "a contradiction is the owner's to settle, before anything is written" "ask the owner which holds"
fold "a fold takes filing's lock" 'scripts/filing lock'
fold "a fold takes filing's backup" 'scripts/filing backup'
fold "a fold writes one dated lesson that replaces those waiting" "one new lesson"
fold "the owner's yes comes before the lock, which a wait could lose" "Ask before the lock, not while holding it"
fold "under the lock, a fold checks nothing changed since it read them" "start again from step 1"
fold "a lesson kept during the fold stays waiting" "leave it waiting and tell the owner"
fold "a fold stamps each lesson it replaces" 'scripts/lessons folded'
fold "a fold writes nothing outside that skill's lessons" 'nothing outside `lessons/<skill>/`'
fold "a fold never changes a skill" "never changes a skill"
fold "a fold releases the lock" 'scripts/filing unlock'
fold "a fold never releases a lock it was refused" "A lock that refused you is someone else's"
under $A "a lesson waits until either fold" "Lessons" "or by a curator"
under $A "a fold takes the same lock as filing" "Filing" "folding a skill's lessons"
under CLAUDE.md "the maintainer lists what is waiting" "Maintainer" "scripts/lessons waiting"
under CLAUDE.md "the maintainer folds when asked, never on its own" "Maintainer" "fold one only when they ask"
under CLAUDE.md "a lesson is stamped only once sessions have the change" "Maintainer" "Leave the lesson waiting until the change is merged and the copies sessions run have it"
under CLAUDE.md "a lesson the folded one replaces is stamped with it" "Maintainer" "Stamp with it each older lesson"
under skills/README.md "a skill's master carries its Lessons section" "Lessons" "*Lessons* section"

# --- nothing sends a lesson anywhere else ------------------------------------------------
hits="$(grep -nE 'Append what this video taught|is where new lessons land|write it into this project.s `content/` so the next video' \
  "$REPO"/plugins/rethread/skills/*/SKILL.md "$REPO"/add-ons/*/skills/*/SKILL.md "$REPO"/skills/*/SKILL.md "$REPO/INTAKE.md")"
if [ -z "$hits" ]; then pass "no skill or project keeps new lessons of its own"
else fail "no skill or project keeps new lessons of its own" "$hits"; fi

echo
[ "$fails" -eq 0 ] && { echo "all passed"; exit 0; } || { echo "$fails failed"; exit 1; }
