#!/usr/bin/env bash
# Checks `bin/brain skills`, the drift report for rethread-owned skills
# (DEVELOPING.md, Skills). It builds a throwaway brain with two skills homed in a
# project's content/, one carried by the plugin, and one maintained elsewhere,
# then installs copies of them and checks what the report says about each.
# Guards: how the plugin is developed and released: bin/brain skills, the skill drift report.
#
#   tests/skills.sh
set -uo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
fails=0
pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n     %s\n' "$1" "$2"; fails=$((fails+1)); }

T="$(mktemp -d)"
trap 'rm -rf "$T"' EXIT

skill() {  # skill <dir> <text>: write a SKILL.md
  mkdir -p "$1"; printf '%s\n' "$2" > "$1/SKILL.md"
}
mkdir -p "$T/brain/projects/p"
cat > "$T/brain/projects/p/INSTRUCTIONS.md" <<'EOF'
---
name: P
description: A project.
account_memory: off
mounts: []
connectors: []
skills:
  - shared: content
  - private: content
  - pdf: Anthropic, built in
---
EOF
skill "$T/brain/projects/p/content/skills/shared" "shared master"
skill "$T/brain/projects/p/content/skills/private" "private master"
skill "$T/brain/plugins/rethread/skills/carried" "carried master"

plugin() {  # plugin <dir> <name>: make <dir> a plugin of that name
  mkdir -p "$1/.claude-plugin"; printf '{"name": "%s", "version": "1.0.0"}\n' "$2" > "$1/.claude-plugin/plugin.json"
}

report() {  # report <copies-root>: run the report, keep its output and status
  out="$(BRAIN_SKILL_COPIES="$1" python3 -I "$REPO/bin/skills.py" "$T/brain" 2>&1)"
  status=$?
}
has() {  # has <label> <pattern>
  if grep -qE "$2" <<<"$out"; then pass "$1"; else fail "$1" "expected /$2/ in:
$out"; fi
}
lacks() {  # lacks <label> <pattern>
  if grep -qE "$2" <<<"$out"; then fail "$1" "did not expect /$2/ in:
$out"; else pass "$1"; fi
}

# --- nothing installed ----------------------------------------------------------
mkdir -p "$T/none"
report "$T/none"
has "a skill with no installed copy says so" '^not installed +shared'
has "a content-homed skill is checked too" '^not installed +private'
lacks "a skill maintained elsewhere is not checked" pdf
[ "$status" -eq 0 ] && pass "nothing installed is not a failure" || fail "nothing installed is not a failure" "exit $status"

# --- copies match ---------------------------------------------------------------
skill "$T/same/session-a/skills/shared" "shared master"
skill "$T/same/session-b/skills/private" "private master"
report "$T/same"
has "a matching copy is in sync" '^in sync +shared'
has "a matching content-homed copy is in sync" '^in sync +private'
[ "$status" -eq 0 ] && pass "in sync exits 0" || fail "in sync exits 0" "exit $status"

# --- a copy changed somewhere else ----------------------------------------------
skill "$T/drift/session-a/skills/shared" "shared, edited in Cowork"
skill "$T/drift/session-b/skills/shared" "shared master"
report "$T/drift"
has "a changed copy is reported as drift" '^DRIFT +shared'
has "the drift names the copy and the file" 'session-a/skills/shared: SKILL.md differs'
lacks "a matching copy beside it isn't reported" session-b
[ "$status" -ne 0 ] && pass "drift exits non-zero" || fail "drift exits non-zero" "exit 0"

# --- a file only on one side is drift too ---------------------------------------
skill "$T/extra/s/skills/shared" "shared master"
printf 'x\n' > "$T/extra/s/skills/shared/notes.md"
report "$T/extra"
has "a file only in the copy is drift" 'notes.md only in the copy'

# --- same size and timestamp, different words ------------------------------------
# A shallow compare trusts matching size and mtime; the report must read the bytes.
skill "$T/stamp/s/skills/shared" "shared masteR"
touch -r "$T/brain/projects/p/content/skills/shared/SKILL.md" "$T/stamp/s/skills/shared/SKILL.md"
report "$T/stamp"
has "a copy with the master's size and timestamp is still read" '^DRIFT +shared'

# --- a skill the plugin carries ---------------------------------------------------
# Counted only inside an installed copy of that plugin: another plugin's skill of
# the same name, or one with no readable plugin.json above it, is not a copy of it.
plugin "$T/synced/bucket/a" rethread; skill "$T/synced/bucket/a/skills/carried" "carried master"
plugin "$T/synced/bucket/b" other;        skill "$T/synced/bucket/b/skills/carried" "someone else's skill"
skill "$T/synced/loose/skills/carried" "no plugin"
mkdir -p "$T/synced/bucket/c/.claude-plugin"; printf 'not json\n' > "$T/synced/bucket/c/.claude-plugin/plugin.json"
skill "$T/synced/bucket/c/skills/carried" "broken plugin"
report "$T/synced"
has "a plugin's skill is in sync, counting only that plugin's copies" '^in sync +carried  \(1 installed\)'
skill "$T/old/rpm/plugin_1/skills/carried" "carried, last version"; plugin "$T/old/rpm/plugin_1" rethread
report "$T/old:$T/synced"
has "an installed plugin that is behind is drift, beside one that is current" '^DRIFT +carried  \(1 of 2 '
out="$(env -u BRAIN_SKILL_COPIES HOME="$T/home" python3 -I "$REPO/bin/skills.py" "$T/brain" 2>&1)"
has "with nothing on disk, a plugin's skill is not installed" '^not installed +carried'
# Where Claude Code keeps the plugins it syncs is searched by default, beside the app's cache.
plugin "$T/home/.claude/plugins/synced/b/p" rethread
skill "$T/home/.claude/plugins/synced/b/p/skills/carried" "carried master"
out="$(env -u BRAIN_SKILL_COPIES HOME="$T/home" python3 -I "$REPO/bin/skills.py" "$T/brain" 2>&1)"
has "Claude Code's synced plugins are searched by default" '^in sync +carried'

# --- the copy an update left behind -------------------------------------------------
# Claude Code keeps the replaced plugin folder beside the new one and names it under
# `staleDirs` in the account folder's manifest.json until it cleans it up. Nothing
# loads it, so it is not drift, and the report says it skipped it.
acct="$T/stale/acct"
plugin "$acct/rethread~g3" rethread; skill "$acct/rethread~g3/skills/carried" "carried master"
plugin "$acct/rethread" rethread;    skill "$acct/rethread/skills/carried" "carried, last version"
printf '{"lastUpdated": 1, "plugins": [], "staleDirs": ["rethread"]}\n' > "$acct/manifest.json"
report "$T/stale"
has "a copy the manifest calls stale is not drift" '^in sync +carried  \(1 installed; 1 stale copy skipped\)'
[ "$status" -eq 0 ] && pass "a stale copy alone does not fail the report" || fail "a stale copy alone does not fail the report" "exit $status"
skill "$acct/rethread~g3/skills/carried" "carried, edited"
report "$T/stale"
has "a loadable copy beside a stale one is still drift" '^DRIFT +carried  \(1 of 1 installed copies; 1 stale copy skipped\)'
lacks "the stale copy is not listed as drifted" 'acct/rethread/skills'
rm -rf "$acct/rethread~g3"
report "$T/stale"
has "with only a stale copy, the skill says it skipped one" '^not installed +carried  \(1 stale copy skipped\)'
# A root named inside another, here the stale folder itself, doesn't cut the walk short.
report "$acct/rethread:$T/stale"
has "a root nested in another still finds the stale mark above it" '^not installed +carried  \(1 stale copy skipped\)'
printf 'not json\n' > "$acct/manifest.json"
report "$T/stale"
has "an unreadable manifest marks nothing stale" '^DRIFT +carried'

# --- the plugin's own folder says what it carries ----------------------------------
skill "$T/brain/plugins/rethread/skills/added" "a new one"
report "$T/none"
has "a skill added to the plugin is checked with no project changed" '^not installed +added'
rm "$T/brain/plugins/rethread/skills/added/SKILL.md"
report "$T/none"
has "a folder in the plugin with no SKILL.md is reported" '^NO MASTER +added'
rmdir "$T/brain/plugins/rethread/skills/added"
p="$T/brain/projects/p/INSTRUCTIONS.md"; cp "$p" "$T/p.before"
awk '{print} /^skills:/{print "  - carried: content"}' "$T/p.before" > "$p"
report "$T/none"
has "a project giving a carried skill another home is reported" '^TWO MASTERS +carried'
cp "$T/p.before" "$p"

# --- an add-on the marketplace lists says what it carries too (#5) -------------------
# Its skill's copies are those inside an installed copy of that add-on, not Rethread's.
mkdir -p "$T/brain/.claude-plugin"
printf '{"plugins": [{"name": "rethread", "source": "./plugins/rethread"}, {"name": "clip", "source": "./plugins/clip"}]}\n' \
  > "$T/brain/.claude-plugin/marketplace.json"
skill "$T/brain/plugins/clip/skills/clipping" "clipping master"
report "$T/none"
has "an add-on's skill is checked" '^not installed +clipping'
plugin "$T/addon/x/clip" clip; skill "$T/addon/x/clip/skills/clipping" "clipping master"
plugin "$T/addon/x/rethread" rethread; skill "$T/addon/x/rethread/skills/clipping" "clipping, in another plugin"
report "$T/addon"
has "an add-on's skill counts only that add-on's installed copies" '^in sync +clipping  \(1 installed\)'
skill "$T/brain/plugins/clip/skills/carried" "carried master"
report "$T/none"
has "a skill two listed plugins carry has two masters" '^TWO MASTERS +carried'
rm -rf "$T/brain/plugins/clip" "$T/brain/.claude-plugin"

# --- two projects give one skill two homes ----------------------------------------
mkdir -p "$T/brain/projects/q"
sed -e 's/^name: P/name: Q/' -e '/  - private: content/d' \
  "$T/brain/projects/p/INSTRUCTIONS.md" > "$T/brain/projects/q/INSTRUCTIONS.md"
report "$T/none"
has "a skill two projects keep in their own content/ is reported, not picked" '^TWO MASTERS +shared'
lacks "a skill only one of them declares has one master" '^TWO MASTERS +private'
[ "$status" -ne 0 ] && pass "two homes exits non-zero" || fail "two homes exits non-zero" "exit 0"
rm -rf "$T/brain/projects/q"

# --- a declared master that isn't there ------------------------------------------
rm -rf "$T/brain/projects/p/content/skills/shared"
report "$T/none"
has "a missing master is reported" '^NO MASTER +shared'
[ "$status" -ne 0 ] && pass "a missing master exits non-zero" || fail "a missing master exits non-zero" "exit 0"

# --- bin/brain runs it -----------------------------------------------------------
# From a clone of its own, on the rethread folder that clone names (#140): the plugin's
# masters are the clone's, the projects that declare skills are the rethread folder's.
R="$T/repo"; mkdir -p "$R/plugins/rethread"
cp -R "$REPO/bin" "$R/bin"
cp -R "$REPO/plugins/rethread/scripts" "$T/brain/plugins/rethread/skills" "$R/plugins/rethread/"
git -C "$R" init -q
out="$(BRAIN_SKILL_COPIES="$T/none" "$R/bin/brain" skills 2>&1)"
[ $? -ne 0 ] && pass "bin/brain skills fails with no rethread folder set" || fail "bin/brain skills fails with no rethread folder set" "$out"
has "and says how to set one" 'bin/brain where <folder>'
echo "# a rethread folder" > "$T/brain/BRAIN.md"
"$R/bin/brain" where "$T/brain" >/dev/null 2>&1
rm -rf "$T/brain/plugins/rethread/skills/carried"
out="$(BRAIN_SKILL_COPIES="$T/none" "$R/bin/brain" skills 2>&1)"
has "bin/brain skills runs the report, with the plugin's master from the clone" '^not installed +carried'
has "and a project's declaration and content master from the rethread folder" '^not installed +private'

echo
[ "$fails" -eq 0 ] && { echo "all passed"; exit 0; } || { echo "$fails failed"; exit 1; }
