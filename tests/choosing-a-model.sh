#!/usr/bin/env bash
# Checks the advice on which model to start a conversation on (#33): one text,
# kept here once, word for word in the three places an owner meets it. The setup
# skill says it once setting up is done, before the walkthrough; the plugin's own
# README keeps it beside *Setting it up*, for an owner with only the zip; and the
# repository's README, a shared rule every session reads first, keeps it so a
# session asked which model to start on answers from it (tests/plugin-rules.sh
# keeps the plugin's copy of it). Only formatting may differ, so each line is
# checked without its leading marker. To change the advice, change TEXT and the
# three copies together. And no skill picks a model of its own.
#
#   tests/choosing-a-model.sh
set -uo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SKILL=plugins/rethread/skills/setup/SKILL.md
fails=0
pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n     %s\n' "$1" "$2"; fails=$((fails+1)); }
has() { # has <file> <label> <fixed string>
  if grep -qF -- "$3" "$REPO/$1" 2>/dev/null; then pass "$2"; else fail "$2" "not in $1: $3"; fi
}
section() { # section <file> <heading>: the lines under it, to the next heading
  awk -v h="## $2" '$0==h{on=1;next} on&&/^## /{exit} on' "$REPO/$1" 2>/dev/null
}

# The text, as the issue gives it (#33), after its title, one line per line of it.
TEXT=(
  "rethread uses whichever model you pick when you start a conversation; it can't switch for you."
  "**A quick, clear question:** \"is this email worth saving, save this link, what have I kept on this?\" Sonnet: fast, and lighter on your limit."
  "**An open discussion that may wander:** thinking a problem through, weighing a source against what you already think, working out where a project stands. Opus: it follows a meandering thread better, and keeping what you concluded comes at the end."
)
carries() { # carries <label> <where> <text>: the text holds every line of it
  local missing="" line
  for line in "${TEXT[@]}"; do grep -qF -- "$line" <<<"$3" || missing+="$line"$'\n'; done
  if [ -z "$missing" ]; then pass "$1"; else fail "$1" "not in $2: $missing"; fi
}

# --- the setup skill says it, once setting up is done -------------------------------
has "$SKILL" "the setup skill titles it as the text does" "**Choosing a model.**"
carries "the setup skill tells the owner which model to start on, once the guard check is refused" \
  "$SKILL, after its guard check" "$(awk '/Last, the guard check/{on=1} on' "$REPO/$SKILL")"
has "$SKILL" "the walkthrough waits for it, so an owner who leaves that partway still has it" \
  "once the guard check below is refused and you have told them how to choose a model"
has "$SKILL" "it is said, asking nothing and writing nothing to the rethread folder" "It asks nothing and writes nothing"

# --- each README keeps it in a section of its own -----------------------------------
carries "the plugin's own README keeps it, for an owner with only the zip" \
  "plugins/rethread/README.md, under ## Choosing a model" "$(section plugins/rethread/README.md "Choosing a model")"
carries "the repository's README keeps it, so every session can answer from it" \
  "README.md, under ## Choosing a model" "$(section plugins/rethread/rules/README.md "Choosing a model")"

# --- no skill, Rethread's, an add-on's or a Cowork one's, names a model --------
# Whether Cowork honours model: in a plugin skill is undocumented, so each runs on
# whichever model the conversation has.
named="$(python3 -I - "$REPO" <<'PY' 2>&1
import pathlib, sys
repo = pathlib.Path(sys.argv[1])
sys.path.insert(0, str(repo / "plugins/rethread/scripts"))
import frontmatter
for s in sorted([*repo.glob("plugins/rethread/skills/*/SKILL.md"), *repo.glob("add-ons/*/skills/*/SKILL.md"),
                *repo.glob("skills/*/SKILL.md")]):
    if "model" in (frontmatter.split(s.read_text())[0] or {}):
        print(s.relative_to(repo))
PY
)"
if [ -z "$named" ]; then pass "no skill names a model in its frontmatter"
else fail "no skill names a model in its frontmatter" "$named"; fi

echo
[ "$fails" -eq 0 ] && { echo "all passed"; exit 0; } || { echo "$fails failed"; exit 1; }
