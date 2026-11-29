#!/usr/bin/env bash
# Checks that a video of any kind is made by one general skill (#64): make-video
# is carried by the plugin beside save, settles what the video is before anything
# is written, says which format has been made and presents no other as experience,
# and has taken the place of simplrstudio-video. No lesson's own words are checked,
# since folding the next one changes them. tests/save-skill.sh checks that the
# plugin names no project, and tests/lessons.sh that its skills read the lessons
# waiting for them.
#
#   tests/make-video.sh
set -uo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
V=plugins/rethread/skills/make-video/SKILL.md
fails=0
pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n     %s\n' "$1" "$2"; fails=$((fails+1)); }
has() { # has <file> <label> <fixed string>
  if grep -qF -- "$3" "$REPO/$1" 2>/dev/null; then pass "$2"; else fail "$2" "not in $1: $3"; fi
}
lacks() { # lacks <file> <label> <fixed string>
  if [ ! -f "$REPO/$1" ]; then fail "$2" "no $1"
  elif grep -qF -- "$3" "$REPO/$1"; then fail "$2" "still in $1: $3"; else pass "$2"; fi
}
under() { # under <file> <label> <heading> <fixed string>
  if grep -qF -- "$4" <<<"$(awk -v h="## $3" '$0==h{on=1;next} on&&/^## /{exit} on' "$REPO/$1" 2>/dev/null)"; then pass "$2"
  else fail "$2" "not under '## $3' in $1: $4"; fi
}

# --- carried, in any of the rethread folder's projects, and kept out of other sessions -------
has "$V" "make-video is a skill the plugin carries" "name: make-video"
desc="$(sed -n 's/^description: //p' "$REPO/$V" 2>/dev/null | head -1)"
for w in "a video of any kind" "only when the owner names the rethread folder"; do
  case "$desc" in *"$w"*) pass "make-video's description says: $w" ;;
    *) fail "make-video's description says: $w" "$desc" ;; esac
done
under "$V" "any of the rethread folder's projects will do" "Where this applies" "Any project will do"
under "$V" "outside the rethread folder it acts only on the owner's word" "Where this applies" "unless the owner names the rethread folder"
under "$V" "with no reach it says what it couldn't read" "Reach" "I couldn't read"
under "$V" "with no reach it stands nothing in for the project" "Reach" "Cowork's memory"
under AGENTS.md "AGENTS.md sends a session without make-video to its master" "Making a video" "$V"

# --- settled first, and nothing written before it -----------------------------------
for what in "**Kind**" "**Sound**" "**Audience**" "**The one thing**"; do
  under "$V" "settled first: $what" "Settle first" "$what"
done
under "$V" "nothing is written before they are settled" "Settle first" "before anything is written"
under "$V" "the project supplies the rest" "What the project supplies" "its README points to"

# --- what has been made, and what hasn't ---------------------------------------------
under "$V" "it says which format has been made" "Formats" "an explainer with music and no voice"
under "$V" "it says how long that one is" "Formats" "about a minute"
under "$V" "a format nobody has made is said to be one" "Formats" "Nobody has made one"
under "$V" "what is worked out for it is labelled" "Formats" "untried"

# --- every stage is there --------------------------------------------------------------
for stage in Script Music "Shot list" Capture Build Review Publish; do
  has "$V" "there is a stage for: $stage" "### $stage"
done

# --- general: no project's path, product or notes ----------------------------------------
for own in "projects/" "~/Movies"; do
  lacks "$V" "the skill doesn't hold a project's own: $own" "$own"
done

# --- one place for lessons -------------------------------------------------------------
under "$V" "what a video taught goes to the skill's lessons" "After the video" "lessons for this skill"
under "$V" "a lesson kept under the replaced skill's name counts too" "Lessons" "this one replaced"

# --- the old skill is gone -----------------------------------------------------------------
[ ! -e "$REPO/skills/simplrstudio-video" ] && pass "the old skill's master is gone" || fail "the old skill's master is gone" "still there"
named="$(git -C "$REPO" grep -lF "simplrstudio-video" -- . ':!tests/make-video.sh' ':!skills/README.md')"
if [ -z "$named" ]; then pass "nothing but its history names the old skill"
else fail "nothing but its history names the old skill" "$(echo $named)"; fi

echo
[ "$fails" -eq 0 ] && { echo "all passed"; exit 0; } || { echo "$fails failed"; exit 1; }
