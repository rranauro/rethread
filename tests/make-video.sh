#!/usr/bin/env bash
# Checks that a video of any kind is made by one general skill: make-video
# is an add-on (#5, tests/add-ons.sh), a plugin of its own beside Rethread's,
# settles what the video is before anything
# is written, says which format has been made and presents no other as experience.
# It offers to study reference videos before the shot list, and has the owner OK
# an edit plan before footage they recorded is rendered (#84).
# tests/what-ships.sh checks that the add-on names no project.
# Guards: what an install receives: the make-video add-on's skill.
#
#   tests/make-video.sh
set -uo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
V=plugins/make-video/skills/make-video/SKILL.md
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
stage() { # stage <file> <label> <stage> <fixed string>
  if grep -qF -- "$4" <<<"$(awk -v h="### $3" '$0==h{on=1;next} on&&/^###? /{exit} on' "$REPO/$1" 2>/dev/null)"; then pass "$2"
  else fail "$2" "not under '### $3' in $1: $4"; fi
}
before() { # before <file> <label> <earlier stage> <later stage>
  local a b
  a="$(grep -nxF -- "### $3" "$REPO/$1" 2>/dev/null | head -1 | cut -d: -f1)"
  b="$(grep -nxF -- "### $4" "$REPO/$1" 2>/dev/null | head -1 | cut -d: -f1)"
  if [ -n "$a" ] && [ -n "$b" ] && [ "$a" -lt "$b" ]; then pass "$2"
  else fail "$2" "in $1, '### $3' is at line ${a:-none}, '### $4' at line ${b:-none}"; fi
}

# --- carried, in any of the rethread folder's projects, and kept out of other sessions -------
has "$V" "make-video is a skill the add-on carries" "name: make-video"
desc="$(sed -n 's/^description: //p' "$REPO/$V" 2>/dev/null | head -1)"
for w in "a video of any kind" "only when the owner names the rethread folder"; do
  case "$desc" in *"$w"*) pass "make-video's description says: $w" ;;
    *) fail "make-video's description says: $w" "$desc" ;; esac
done
under "$V" "any of the rethread folder's projects will do" "Where this applies" "Any project will do"
under "$V" "outside the rethread folder it acts only on the owner's word" "Where this applies" "unless the owner names the rethread folder"
under "$V" "with no reach it says what it couldn't read" "Reach" "I couldn't read"
under "$V" "with no reach it stands nothing in for the project" "Reach" "Cowork's memory"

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
for stage in Script References Music "Shot list" Capture "Edit plan" Build Review Publish; do
  has "$V" "there is a stage for: $stage" "### $stage"
done

# --- reference videos, studied before the shot list (#84) --------------------------------
before "$V" "references come before the shot list" References "Shot list"
stage "$V" "the owner can skip the references" References "They can skip it"
stage "$V" "it says what it could not see in a reference" References "what you could not see"
stage "$V" "it doesn't guess at what it could not see" References "Never fill a gap with a guess"
stage "$V" "only pacing and technique are borrowed" References "Borrow pacing and technique only"
stage "$V" "no footage, words or music are borrowed" References "never another video's footage, words or music"
stage "$V" "the owner agrees what is borrowed" References "Agree with the owner, one by one"
stage "$V" "the choices are saved in the project's content" References "in the project's \`content/\`, as \`<video>-references.md\`"
stage "$V" "the references are labelled untried" References "*Untried.*"
stage "$V" "it says what to do with no tool for watching video" References "With no tool for watching video"
stage "$V" "the shot list follows what was chosen" "Shot list" "(*References*)"

# --- footage the owner recorded, cut only to a plan they OK (#84) --------------------------
before "$V" "the edit plan comes before the build" "Edit plan" Build
stage "$V" "the edit plan is for footage the owner recorded" "Edit plan" "footage the owner recorded"
stage "$V" "nothing is rendered until the owner OKs the plan" "Edit plan" "until they OK it"
stage "$V" "the plan lists the retakes" "Edit plan" "**Retakes:**"
stage "$V" "the plan lists the pauses to cut" "Edit plan" "**Pauses:**"
stage "$V" "the edit plan is saved in the project's content" "Edit plan" "in the project's \`content/\`, as \`<video>-edit-plan.md\`"
stage "$V" "the edit plan is labelled untried" "Edit plan" "*Untried.*"
stage "$V" "the build follows what was chosen" Build "Follow the choices in *References*"
stage "$V" "the build renders only from a plan they OK'd" Build "render only from an edit plan"

# --- general: no project's path, product or notes ----------------------------------------
for own in "projects/" "~/Movies"; do
  lacks "$V" "the skill doesn't hold a project's own: $own" "$own"
done

# --- one place for what the work taught (#53) ---------------------------------------------
under "$V" "what a video taught about the skill is a next step for rethread" "After the video" "a next step for the \`rethread\` project"
lacks "$V" "nothing is read before the skill runs to override it" "lessons"

echo
[ "$fails" -eq 0 ] && { echo "all passed"; exit 0; } || { echo "$fails failed"; exit 1; }
