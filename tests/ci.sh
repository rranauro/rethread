#!/usr/bin/env bash
# Checks that a PR is gated on every test (#47): bin/test is the one list of
# tests, GitHub's workflow and kit's ship gate both run it, and kit is told how
# PRs merge here.
#
#   tests/ci.sh
set -uo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
fails=0
pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n     %s\n' "$1" "$2"; fails=$((fails+1)); }

RUNNER="$REPO/bin/test"
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT

# --- bin/test runs every tests/*.sh, and fails if any one fails -----------------
# Run on a throwaway set, so this test never runs the real one (it is in it).
# A set's files are picked up by the glob alone: there is no list to add one to.
mkdir -p "$TMP/pass" "$TMP/fail"
for d in pass fail; do
  for n in a b; do printf '#!/usr/bin/env bash\ntouch "%s/%s-%s"\n' "$TMP" "$d" "$n" > "$TMP/$d/$n.sh"; done
done
printf '#!/usr/bin/env bash\nexit 1\n' > "$TMP/fail/0.sh"

if "$RUNNER" "$TMP/pass" >/dev/null 2>&1 && [ -f "$TMP/pass-a" ] && [ -f "$TMP/pass-b" ]; then
  pass "bin/test passes when every test passes, and runs each"
else fail "bin/test passes when every test passes, and runs each" "non-zero exit or a test not run"; fi

if "$RUNNER" "$TMP/fail" >"$TMP/out" 2>&1; then fail "bin/test fails when one test fails" "exit 0 with 0.sh failing"
else pass "bin/test fails when one test fails"; fi
if [ -f "$TMP/fail-a" ] && [ -f "$TMP/fail-b" ] && grep -qF "FAILED $TMP/fail/0.sh" "$TMP/out"; then
  pass "bin/test runs the rest after a failure, and names the one that failed"
else fail "bin/test runs the rest after a failure, and names the one that failed" "stopped early or 0.sh not named"; fi

# --- every test passes on a fresh checkout with no content ----------------------
# What GitHub runs on: the tracked files in a plain clone, not a worktree. The
# copy runs bin/test itself, so it skips this section rather than recursing.
if [ -z "${BIN_TEST_FRESH:-}" ]; then
  mkdir -p "$TMP/fresh"
  git -C "$REPO" ls-files -z | (cd "$REPO" && xargs -0 tar -cf -) | tar -xf - -C "$TMP/fresh"
  git -C "$TMP/fresh" init -q && git -C "$TMP/fresh" add -A && \
    git -C "$TMP/fresh" -c user.name=t -c user.email=t@t commit -qm fresh
  if BIN_TEST_FRESH=1 "$TMP/fresh/bin/test" >"$TMP/fresh.out" 2>&1; then
    pass "every test passes on a fresh checkout with no content"
  else fail "every test passes on a fresh checkout with no content" "$(grep -E '^(FAIL|FAILED)' "$TMP/fresh.out" | tr '\n' ' ')"; fi
fi

# --- bin/test is the one list: GitHub and kit run it, nothing else loops ---------
WF="$REPO/.github/workflows/tests.yml"
if [ -f "$WF" ]; then pass "a tests workflow exists"; else fail "a tests workflow exists" "missing $WF"; WF=/dev/null; fi
if grep -qE '^on:' "$WF" && grep -qE '^ +pull_request:' "$WF"; then pass "the workflow runs on pull requests"
else fail "the workflow runs on pull requests" "no pull_request trigger"; fi

# under <heading>: CLAUDE.md's lines in that section.
under() { sed -n "/^$1\$/,/^## /p" "$REPO/CLAUDE.md"; }
gate="$(under '## Ship gate' | sed -n 's/^- run: `\(.*\)`$/\1/p')"
runs="$(sed -n 's/^ *- run: //p' "$WF")"
if [ -n "$gate" ] && [ "$gate" = "$runs" ]; then pass "the workflow runs exactly kit's ship gate ($gate)"
else fail "the workflow runs exactly kit's ship gate" "ship gate '$gate', workflow runs '$runs'"; fi
if [ "$gate" = "bin/test" ]; then pass "the ship gate is bin/test"
else fail "the ship gate is bin/test" "it is '$gate'"; fi

others="$(git -C "$REPO" grep -lE 'for [a-z]+ in [^;]*tests/\*\.sh' -- . ':!bin/test' ':!tests/ci.sh')"
if [ -z "$others" ]; then pass "no other file keeps its own loop over tests/*.sh"
else fail "no other file keeps its own loop over tests/*.sh" "$others"; fi

# --- kit knows how PRs merge here ----------------------------------------------
if under '## Auto-merge' | grep -qxF -- '- method: merge'; then pass "CLAUDE.md: auto-merge uses a merge commit"
else fail "CLAUDE.md: auto-merge uses a merge commit" "no '- method: merge' under ## Auto-merge"; fi
if under '## Draft checks' | grep -qxF -- '- full'; then pass "CLAUDE.md: drafts run the full checks"
else fail "CLAUDE.md: drafts run the full checks" "no '- full' under ## Draft checks"; fi

echo
if [ "$fails" -eq 0 ]; then echo "all passed"; exit 0; fi
echo "$fails failed"; exit 1
