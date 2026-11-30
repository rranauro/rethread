#!/usr/bin/env bash
# Checks that no session tells one install from another (#139, decided
# 2026-11-27 on #103, partly reversing #127): asked for a change to how the
# brain runs that a lesson can't make, every session says it can't be done
# there and stops, saving no conclusion; a refusal never offers a conclusion or
# says to report on #1, and a failed guard check is uninstalled; nothing a
# session reading the shared rules reads offers /distill. And no developer-only
# branch comes back into the rules, prompts, the plugin's skills or its hooks.
#
#   tests/one-install.sh
set -uo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
fails=0
pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n     %s\n' "$1" "$2"; fails=$((fails+1)); }

# has <description> <text> <fixed string>
has() {
  case "$2" in
    *"$3"*) pass "$1" ;;
    *) fail "$1" "missing: $3" ;;
  esac
}

# What every session reads, or what acts on it: the plugin's copy of the shared
# rules, its skills and its hooks (AGENTS.md, Where the rules are read from).
# Maintainer files (CLAUDE.md, .claude/skills/) are not here. The copy stands
# for its masters only while it matches them, so that is checked first.
if "$REPO/bin/brain" rules --check >/dev/null 2>&1; then pass "the plugin's rules match their masters"
else fail "the plugin's rules match their masters" "run bin/brain rules"; fi
readers=()
while IFS= read -r f; do readers+=("$f"); done < <(git -C "$REPO" ls-files -- \
  'plugins/rethread/rules/*' 'plugins/rethread/skills/*.md' \
  'plugins/rethread/hooks/*.py' 'plugins/rethread/hooks/*.md')

# --- no install is told from another ------------------------------------------------
# AGENTS.md's old section, "Which install this is", is one of these phrases.
branch="$(cd "$REPO" && grep -niE "developer'?s install|plugin-only install|which install|for your install|in either install|install with(out)? (a|no) maintainer" "${readers[@]}")"
if [ -z "$branch" ]; then pass "no rule, prompt, skill or refusal names a kind of install"
else fail "no rule, prompt, skill or refusal names a kind of install" "$branch"; fi

agents="$(<"$REPO/AGENTS.md")"

# --- a change to how rethread runs ------------------------------------------------
runs="$(sed -n '/^## For the curator/,/^## /p' <<<"$agents" | grep -F '**How rethread runs isn'"'"'t yours to change**')"
has "a change a lesson can't make: say it can't be done here, stop, save no conclusion" "$runs" \
  "tell the owner it can't be done from this session, and stop: save no conclusion for it."
has "a lesson still carries what doing the work taught" "$runs" "is a lesson (*Lessons* below)"

# A refusal's reason is followed as written (AGENTS.md, For the curator), so no
# house-rules refusal or guard check offers a conclusion or sends the owner to
# #1, and both refusals for how rethread runs say to save none.
offers="$(cd "$REPO" && grep -nE 'as a conclusion|on #1([^0-9]|$)' plugins/rethread/hooks/*.py plugins/rethread/hooks/README.md)"
if [ -z "$offers" ]; then pass "no refusal or guard check offers a conclusion or sends the owner to #1"
else fail "no refusal or guard check offers a conclusion or sends the owner to #1" "$offers"; fi
if (cd "$REPO/plugins/rethread/hooks" && python3 -B -c '
import brain, sys
sys.exit(not ("save no conclusion for it" in brain.RUN_HOW
              and all(brain.WHY[k].endswith(brain.RUN_HOW) for k in ("run", "intake"))))'); then
  pass "refusing a change to how rethread runs or to Intake's: it can't be done here, save no conclusion"
else fail "refusing a change to how rethread runs or to Intake's: it can't be done here, save no conclusion" \
  "brain.WHY run and intake must end with RUN_HOW, which says to save no conclusion"; fi

# --- the guard check ---------------------------------------------------------------
hooks="$(sed -n '/^## Installing them/,/^## /p' "$REPO/plugins/rethread/hooks/README.md")"
has "a failed guard check: uninstall the plugin and stop" "$hooks" \
  "If any of these goes another way, uninstall the \`rethread\` plugin and stop."
setup="$(sed -n '/^## Setting up/,/^## /p' "$REPO/README.md")"
has "setting up sends a failed check to the hooks README" "$setup" \
  "\`plugins/rethread/hooks/README.md\` *Installing them* goes another way, do what that section says."

# --- distilling ---------------------------------------------------------------------
# A source is distilled at close. The maintainer's row of the roles table is
# Claude Code's job, which CLAUDE.md governs, so it may name /distill.
offers="$(cd "$REPO" && grep -nF '`/distill' "${readers[@]}" | grep -vF '| **Maintainer** |')"
if [ -z "$offers" ]; then pass "nothing a session reading the shared rules reads offers /distill"
else fail "nothing a session reading the shared rules reads offers /distill" "$offers"; fi
has "close distils in every session" "$(<"$REPO/prompts/distill.md")" "the close of a conversation (the \`close\` skill)"

# --- where a rule is read from (#16) --------------------------------------------------
# A session that looked for a prompt in the rethread folder, found none, and said
# the install lacked it, then passed that off as "can't run the helpers".
where="$(sed -n '/^## Where the rules are read from/,/^## /p' <<<"$agents")"
has "a shared rule is never missing because the rethread folder has none" "$where" \
  "**A shared rule is never missing from an install.**"
has "a shared rule is read at the plugin's copy, never looked for in the rethread folder" "$where" \
  "never tell the owner one isn't there because the rethread folder has none: read it at the plugin's copy."
filing="$(sed -n '/^## Filing/,/^## /p' <<<"$agents")"
has "a skipped filing tells the owner the true reason" "$filing" \
  "tell the owner what is waiting and why: that you can't run the scripts."
has "a rule not found is never the reason to skip" "$filing" \
  "a rule you didn't find is read at the plugin's copy (*Where the rules are read from*), never a reason to skip."
# The hooks' code may name a function helper; what a session reads as a rule may not.
helpers="$(cd "$REPO" && grep -niwE 'helpers?' $(printf '%s\n' "${readers[@]}" | grep '\.md$'))"
if [ -z "$helpers" ]; then pass "no rule, prompt or skill says \"helpers\": they say the scripts"
else fail "no rule, prompt or skill says \"helpers\": they say the scripts" "$helpers"; fi

echo
if [ "$fails" -eq 0 ]; then echo "all passed"; exit 0; fi
echo "$fails failed"
exit 1
