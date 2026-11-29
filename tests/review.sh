#!/usr/bin/env bash
# Checks that a clone carries none of one developer's own tooling in its Claude
# Code settings (#143), and that kit's review sources stay declared (#49): the
# tracked settings enable no plugin and register no hook, the repository's own
# ignore rules keep per-person settings out of git, Claude Code copies them into
# the worktrees it makes, and the tracked CLAUDE.md declares both review sources.
#
#   tests/review.sh
set -uo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
fails=0
pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n     %s\n' "$1" "$2"; fails=$((fails+1)); }

# --- the tracked settings enable no plugin and register no hook ----------------
found=""
if git -C "$REPO" ls-files --error-unmatch .claude/settings.json >/dev/null 2>&1; then
  # A plugin set to false enables nothing, so only a true one counts.
  found="$(python3 -c '
import json, sys
d = json.load(open(sys.argv[1]))
print(" ".join(k for k, on in (
    ("enabledPlugins", any(v is True for v in d.get("enabledPlugins", {}).values())),
    ("extraKnownMarketplaces", bool(d.get("extraKnownMarketplaces"))),
    ("hooks", bool(d.get("hooks")))) if on))
' "$REPO/.claude/settings.json" 2>&1)" || found="settings that do not parse: $found"
fi
if [ -z "$found" ]; then pass "the tracked settings enable no plugin and register no hook"
else fail "the tracked settings enable no plugin and register no hook" "it sets: $found"; fi

# --- the repository's own ignore rules keep per-person settings out of git -----
# core.excludesFile is pointed at nothing, so a machine's global ignore can't answer.
if git -C "$REPO" -c core.excludesFile=/dev/null check-ignore -q --no-index .claude/settings.local.json; then
  pass "the repository ignores .claude/settings.local.json with no global ignore"
else fail "the repository ignores .claude/settings.local.json with no global ignore" "not matched by its own .gitignore"; fi
if git -C "$REPO" ls-files --error-unmatch .claude/settings.local.json >/dev/null 2>&1; then
  fail ".claude/settings.local.json is not tracked" "git tracks it"
else pass ".claude/settings.local.json is not tracked"; fi

# --- Claude Code copies them into each worktree it makes -----------------------
if [ -f "$REPO/.worktreeinclude" ] && grep -qxF '.claude/settings.local.json' "$REPO/.worktreeinclude"; then
  pass ".worktreeinclude lists .claude/settings.local.json"
else fail ".worktreeinclude lists .claude/settings.local.json" "missing from $REPO/.worktreeinclude"; fi

# --- the maintainer's rules say where per-person tooling lives -----------------
if grep -qF '.claude/settings.local.json' "$REPO/CLAUDE.md"; then pass "CLAUDE.md names .claude/settings.local.json"
else fail "CLAUDE.md names .claude/settings.local.json" "not found"; fi
if grep -qF 'hook `.claude/settings.json` registers' "$REPO/CLAUDE.md"; then
  fail "CLAUDE.md no longer says the tracked settings register kit's review" "it still does"
else pass "CLAUDE.md no longer says the tracked settings register kit's review"; fi

# --- the tracked CLAUDE.md declares both review sources --------------------------
sources="$(sed -n '/^## Review sources$/,/^## /p' "$REPO/CLAUDE.md" | sed -n 's/^- //p')"
for s in copilot claude-review; do
  if printf '%s\n' "$sources" | grep -qx "$s"; then pass "CLAUDE.md: review sources include $s"
  else fail "CLAUDE.md: review sources include $s" "got: $(printf '%s' "$sources" | tr '\n' ' ')"; fi
done
kit_line="$(grep -n '^## Kit$' "$REPO/CLAUDE.md" | cut -d: -f1)"
src_line="$(grep -n '^## Review sources$' "$REPO/CLAUDE.md" | cut -d: -f1)"
if [ -n "$kit_line" ] && [ -n "$src_line" ] && [ "$src_line" -gt "$kit_line" ]; then
  pass "CLAUDE.md: review sources sit in the Kit block"
else fail "CLAUDE.md: review sources sit in the Kit block" "## Kit at '$kit_line', ## Review sources at '$src_line'"; fi

echo
if [ "$fails" -eq 0 ]; then echo "all passed"; exit 0; fi
echo "$fails failed"; exit 1
