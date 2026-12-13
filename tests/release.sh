#!/usr/bin/env bash
# Checks the plugins' release (#136, #5): a PR leaves every plugin's version alone,
# and bin/release, which the release workflow runs on main, sets the next minor
# version of each plugin the marketplace lists after a change to it has merged, the
# same in its plugin.json, its skills and, for Rethread's, scripts/VERSION, leaving
# a plugin that didn't change as it was. Run on throwaway repositories, never this one.
#
#   tests/release.sh
set -uo pipefail
# bin/release commits, and a CI runner has no git identity of its own.
export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t
# The names a release checks what ships for (bin/leaks.py, #161): no one's.
export BRAIN_NAMES=Examplia

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
RELEASE="$REPO/bin/release"
fails=0
pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n     %s\n' "$1" "$2"; fails=$((fails+1)); }
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT

R="$T/repo"; P="$R/plugins/rethread"
g() { git -C "$R" -c user.name=t -c user.email=t@t "$@"; }
mkdir -p "$P/.claude-plugin" "$P/skills/save" "$P/skills/close" "$P/scripts"
printf '{\n  "name": "second-brain",\n  "version": "1.4.0"\n}\n' > "$P/.claude-plugin/plugin.json"
for s in save close; do
  printf -- '---\nname: %s\n---\n\n# %s\n\nThis is version 1.4.0. It does things.\n' "$s" "$s" > "$P/skills/$s/SKILL.md"
done
printf '1.4.0\n' > "$P/scripts/VERSION"
printf 'notes\n' > "$R/README.md"
git init -q -b main "$R" && g add -A && g commit -qm start

# stamps: what bin/release --stamps lists, plugin.json's version first, on one line.
stamps() { (cd "$R" && "$RELEASE" --stamps 2>/dev/null) | cut -d' ' -f1 | xargs; }
commits() { g rev-list --count HEAD; }
# branch <name> <file> <text>: a branch off main that writes one file.
branch() { g checkout -q -b "$1" main && printf '%s\n' "$3" > "$R/$2" && g add -A && g commit -qm "$1" && g checkout -q main; }
merge() { g merge -q --no-ff -m "Merge $1" "$1"; }
release() { (cd "$R" && "$RELEASE" 2>&1); }

# --- nothing to release on a fresh start ------------------------------------------
before="$(commits)"; out="$(release)"
if [ "$(commits)" = "$before" ] && [ "$(stamps)" = "1.4.0 1.4.0 1.4.0 1.4.0" ]; then pass "with no change since the last version, it releases nothing"
else fail "with no change since the last version, it releases nothing" "$out / $(stamps)"; fi

# --- two PRs open at once, merged in turn ------------------------------------------
branch one plugins/rethread/skills/save/notes.md "one"
branch two plugins/rethread/scripts/filing "two"
merge one; out="$(release)"
first="$(stamps)"
if [ "$first" = "1.5.0 1.5.0 1.5.0 1.5.0" ]; then pass "the first merged change is released as the next minor, in every stamp"
else fail "the first merged change is released as the next minor, in every stamp" "$out / $first"; fi
case "$out" in *1.5.0*) pass "it says which version it released" ;; *) fail "it says which version it released" "$out" ;; esac
if [ "$(g log -1 --format=%s)" != "Merge one" ] && g diff --quiet HEAD -- && [ "$(g diff --name-only HEAD^ HEAD | sort | xargs)" = \
  "plugins/rethread/.claude-plugin/plugin.json plugins/rethread/scripts/VERSION plugins/rethread/skills/close/SKILL.md plugins/rethread/skills/save/SKILL.md" ]
then pass "the release is one commit that changes only the stamps"
else fail "the release is one commit that changes only the stamps" "$(g log -1 --format=%s): $(g diff --name-only HEAD^ HEAD | xargs)"; fi
merge two; out="$(release)"
if [ "$(stamps)" = "1.6.0 1.6.0 1.6.0 1.6.0" ]; then pass "the second, merged after it, gets a version no earlier release used"
else fail "the second, merged after it, gets a version no earlier release used" "$out / $(stamps)"; fi

# --- run again, or after a change outside the plugin: nothing --------------------
before="$(commits)"; out="$(release)"
if [ "$(commits)" = "$before" ]; then pass "run again with nothing to release, it does nothing"
else fail "run again with nothing to release, it does nothing" "$out"; fi
branch docs README.md "more notes"; merge docs
before="$(commits)"; out="$(release)"
if [ "$(commits)" = "$before" ] && [ "$(stamps)" = "1.6.0 1.6.0 1.6.0 1.6.0" ]; then pass "a change outside the plugin is not released"
else fail "a change outside the plugin is not released" "$out / $(stamps)"; fi

# --- a run that was missed is caught by the next ---------------------------------
branch three plugins/rethread/skills/close/notes.md "three"
branch four plugins/rethread/skills/save/notes.md "four"
merge three; merge four; out="$(release)"
if [ "$(stamps)" = "1.7.0 1.7.0 1.7.0 1.7.0" ]; then pass "two merges with one missed run between them are released together, newer than before"
else fail "two merges with one missed run between them are released together, newer than before" "$out / $(stamps)"; fi

# --- a skill added at an older version is stamped with the new one ---------------
g checkout -q -b five main~1
mkdir -p "$P/skills/discuss"; printf -- '---\nname: discuss\n---\n\nThis is version 1.6.0.\n' > "$P/skills/discuss/SKILL.md"
g add -A && g commit -qm five && g checkout -q main && merge five; out="$(release)"
if [ "$(stamps)" = "1.8.0 1.8.0 1.8.0 1.8.0 1.8.0" ]; then pass "a skill a PR added at an older version states the released one"
else fail "a skill a PR added at an older version states the released one" "$out / $(stamps)"; fi

# --- a version a skill cites in prose isn't a stamp -------------------------------
branch six plugins/rethread/skills/close/SKILL.md "$(printf -- '---\nname: close\n---\n\nThis is version 1.8.0. It needs Claude Code 2.1.0.')"
merge six; out="$(release)"
if [ "$(stamps)" = "1.9.0 1.9.0 1.9.0 1.9.0 1.9.0" ] && grep -qF "Claude Code 2.1.0" "$P/skills/close/SKILL.md"; then
  pass "a version a skill cites in prose is left alone, and doesn't stop the release"
else fail "a version a skill cites in prose is left alone, and doesn't stop the release" "$out / $(stamps)"; fi

# --- a plugin that names the developer's isn't released (#161) ---------------------
branch leak plugins/rethread/skills/save/notes.md "As Examplia said, in /Users/someone/x."; merge leak
before="$(commits)"; out="$(release)"
if [ "$(commits)" = "$before" ] && [ "$(stamps)" = "1.9.0 1.9.0 1.9.0 1.9.0 1.9.0" ] \
  && [[ "$out" == *"skills/save/notes.md:1"* ]] && [[ "$out" != *Examplia* ]]; then
  pass "a plugin that names the owner or a home folder isn't released, and the refusal says where, not what"
else fail "a plugin that names the owner or a home folder isn't released, and the refusal says where, not what" "$out / $(stamps)"; fi
printf 'As the owner said.\n' > "$P/skills/save/notes.md"; g commit -qam unleak
before="$(commits)"; out="$(BRAIN_NAMES= release)"
if [ "$(commits)" = "$before" ] && [[ "$out" == *"BRAIN_NAMES"* ]]; then pass "with no names to check for, nothing is released, and it says why"
else fail "with no names to check for, nothing is released, and it says why" "$out"; fi

# --- the release stages only the stamps, and only on main ---------------------------
branch seven plugins/rethread/skills/save/notes.md "seven"; merge seven
printf 'wip\n' > "$P/skills/save/draft.md"; out="$(release)"
if [ "$(stamps)" = "1.10.0 1.10.0 1.10.0 1.10.0 1.10.0" ] && [ -z "$(g ls-files -- "$P/skills/save/draft.md")" ]; then
  pass "the release commits only the stamps, not a file it didn't write"
else fail "the release commits only the stamps, not a file it didn't write" "$out / $(g ls-files -- "$P/skills/save/draft.md")"; fi
rm "$P/skills/save/draft.md"
g checkout -q -b eight main && printf 'eight\n' > "$P/skills/save/notes.md" && g add -A && g commit -qm eight
before="$(commits)"; out="$(release)"
if [ "$(commits)" = "$before" ] && case "$out" in *main*) true ;; *) false ;; esac; then pass "off main, it refuses to release, and says so"
else fail "off main, it refuses to release, and says so" "$out"; fi
g checkout -q main

# --- --stamps fails on one that disagrees -----------------------------------------
printf '1.2.3\n' > "$P/scripts/VERSION"
if out="$(cd "$R" && "$RELEASE" --stamps 2>&1)"; then fail "--stamps fails where a stamp isn't plugin.json's" "passed: $out"
else case "$out" in *"scripts/VERSION 1.2.3"*) pass "--stamps fails where a stamp isn't plugin.json's, and names it" ;;
  *) fail "--stamps fails where a stamp isn't plugin.json's, and names it" "$out" ;; esac; fi
g checkout -q -- "$P/scripts/VERSION"

# --- a PR that changes the version fails ------------------------------------------
# --check compares HEAD with its merge-base with the base it is given, as the
# tests do on a PR against origin/main.
check() { (cd "$R" && "$RELEASE" --check "$1" 2>&1); }
g checkout -q -b plain main && printf 'x\n' > "$P/skills/save/more.md" && g add -A && g commit -qm plain
if out="$(check main)"; then pass "a PR that changes the plugin and not its version passes"
else fail "a PR that changes the plugin and not its version passes" "$out"; fi
g checkout -q -b bumped main
sed -i.bak 's/1\.10\.0/1.11.0/' "$P/.claude-plugin/plugin.json" "$P/scripts/VERSION" "$P"/skills/*/SKILL.md && find "$P" -name '*.bak' -delete
g add -A && g commit -qm bumped
if out="$(check main)"; then fail "a PR that changes the plugin's version fails" "passed"
else case "$out" in *1.10.0*1.11.0*) pass "a PR that changes the plugin's version fails, and says from what to what" ;;
  *) fail "a PR that changes the plugin's version fails, and says from what to what" "$out" ;; esac; fi
# A branch cut before a release isn't changing the version: the release is main's.
g checkout -q -b behind main~2 && printf 'y\n' > "$P/skills/close/more.md" && g add -A && g commit -qm behind
if out="$(check main)"; then pass "a branch behind a release on main passes"
else fail "a branch behind a release on main passes" "$out"; fi
# A skill a PR adds at main's version stays valid after a release lands on main:
# the PR's checks run on the merge with main, and the next release restamps it.
g checkout -q -b nine main~2
mkdir -p "$P/skills/examine"; printf -- '---\nname: examine\n---\n\nThis is version %s.\n' "$(cd "$R" && "$RELEASE" --stamps | head -1 | cut -d' ' -f1)" > "$P/skills/examine/SKILL.md"
g add -A && g commit -qm nine && g checkout -q -b nine-merge main && g merge -q --no-ff -m "merge ref" nine
if out="$(check main)"; then pass "a skill a PR added passes on the merge with a newer main"
else fail "a skill a PR added passes on the merge with a newer main" "$out"; fi
# ...but an existing skill that disagrees still fails there.
sed -i.bak 's/This is version [0-9.]*\./This is version 0.0.1./' "$P/skills/save/SKILL.md" && rm "$P/skills/save/SKILL.md.bak"
if out="$(check main)"; then fail "on a PR, a skill main has that states another version fails" "passed"
else pass "on a PR, a skill main has that states another version fails"; fi
g checkout -q -- "$P/skills/save/SKILL.md"
# A skill with no stamp line can't be released.
printf -- '---\nname: save\n---\n\nNo version here.\n' > "$P/skills/save/SKILL.md"
if out="$(check main)"; then fail "a skill with no 'This is version' line fails" "passed"
else pass "a skill with no 'This is version' line fails"; fi
g checkout -q -- "$P/skills/save/SKILL.md"
g checkout -q main

# --- every plugin the marketplace lists, each on its own (#5) ----------------------
# Rethread's plugin and an add-on beside it: each gets a version of its own, raised
# only when it changed, and a release of both is one commit naming each.
A="$T/addons"; ga() { git -C "$A" -c user.name=t -c user.email=t@t "$@"; }
RP="$A/plugins/rethread"; AP="$A/plugins/clip"
mkdir -p "$RP/.claude-plugin" "$RP/skills/save" "$RP/scripts" "$AP/.claude-plugin" "$AP/skills/clip" "$A/.claude-plugin"
printf '{\n  "plugins": [\n    {"name": "rethread", "source": "./plugins/rethread"},\n    {"name": "clip", "source": "./plugins/clip"}\n  ]\n}\n' > "$A/.claude-plugin/marketplace.json"
printf '{\n  "name": "rethread",\n  "version": "2.3.0"\n}\n' > "$RP/.claude-plugin/plugin.json"
printf -- '---\nname: save\n---\n\nThis is version 2.3.0.\n' > "$RP/skills/save/SKILL.md"; printf '2.3.0\n' > "$RP/scripts/VERSION"
git init -q -b main "$A" && ga add -A && ga commit -qm start
# landed <name> <file> <text>: a branch off main that writes one file, merged.
landed() { ga checkout -q -b "$1" main && mkdir -p "$(dirname "$A/$2")" && printf '%s\n' "$3" > "$A/$2" && ga add -A && ga commit -qm "$1" \
  && ga checkout -q main && ga merge -q --no-ff -m "Merge $1" "$1"; }
astamps() { (cd "$A" && "$RELEASE" --stamps 2>/dev/null) | grep -F "$1" | cut -d' ' -f1 | sort -u | xargs; }
arelease() { (cd "$A" && "$RELEASE" 2>&1); }
acheck() { (cd "$A" && "$RELEASE" --check main 2>&1); }

ga checkout -q -b add-clip main
printf '{\n  "name": "clip",\n  "version": "1.0.0"\n}\n' > "$AP/.claude-plugin/plugin.json"
printf -- '---\nname: clip\n---\n\nThis is version 1.0.0.\n' > "$AP/skills/clip/SKILL.md"
ga add -A && ga commit -qm add-clip
if out="$(acheck)"; then pass "a PR that adds an add-on at 1.0.0 passes"
else fail "a PR that adds an add-on at 1.0.0 passes" "$out"; fi
sed -i.bak 's/1\.0\.0/1.3.0/' "$AP/.claude-plugin/plugin.json" "$AP/skills/clip/SKILL.md" && find "$AP" -name '*.bak' -delete
if out="$(acheck)"; then fail "a PR that adds an add-on at another version fails" "passed"
else case "$out" in *clip*1.0.0*) pass "a PR that adds an add-on at another version fails, and says it starts at 1.0.0" ;;
  *) fail "a PR that adds an add-on at another version fails, and says it starts at 1.0.0" "$out" ;; esac; fi
ga checkout -q -- "$AP" && ga checkout -q main && ga merge -q --no-ff -m "Merge add-clip" add-clip
before="$(ga rev-list --count HEAD)"; out="$(arelease)"
if [ "$(ga rev-list --count HEAD)" = "$before" ] && [ "$(astamps plugins/clip)" = "1.0.0" ]; then
  pass "an add-on's first manifest is its first release: merging it releases nothing"
else fail "an add-on's first manifest is its first release: merging it releases nothing" "$out / $(astamps plugins/clip)"; fi

landed clip-one plugins/clip/skills/clip/notes.md "one"; out="$(arelease)"
if [ "$(astamps plugins/clip)" = "1.1.0" ] && [ "$(astamps plugins/rethread)" = "2.3.0" ]; then
  pass "a change to the add-on raises its version, and leaves Rethread's as it was"
else fail "a change to the add-on raises its version, and leaves Rethread's as it was" "$out / clip $(astamps plugins/clip), rethread $(astamps plugins/rethread)"; fi
if [ "$(ga diff --name-only HEAD^ HEAD | sort | xargs)" = "plugins/clip/.claude-plugin/plugin.json plugins/clip/skills/clip/SKILL.md" ]; then
  pass "an add-on's release changes only its stamps, and it has no scripts' stamp"
else fail "an add-on's release changes only its stamps, and it has no scripts' stamp" "$(ga diff --name-only HEAD^ HEAD | xargs)"; fi

landed save-one plugins/rethread/skills/save/notes.md "one"; out="$(arelease)"
if [ "$(astamps plugins/rethread)" = "2.4.0" ] && [ "$(astamps plugins/clip)" = "1.1.0" ]; then
  pass "a change to Rethread alone raises its version, and leaves the add-on's as it was"
else fail "a change to Rethread alone raises its version, and leaves the add-on's as it was" "$out / rethread $(astamps plugins/rethread), clip $(astamps plugins/clip)"; fi

landed both-a plugins/rethread/skills/save/notes.md "two"; landed both-b plugins/clip/skills/clip/notes.md "two"
before="$(ga rev-list --count HEAD)"; out="$(arelease)"
subject="$(ga log -1 --format=%s)"
if [ "$(ga rev-list --count HEAD)" = "$((before + 1))" ] && [ "$(astamps plugins/rethread)" = "2.5.0" ] && [ "$(astamps plugins/clip)" = "1.2.0" ] \
  && [[ "$subject" == *rethread*2.5.0* ]] && [[ "$subject" == *clip*1.2.0* ]]; then
  pass "both changed: one release commit raises each, and names each plugin it released"
else fail "both changed: one release commit raises each, and names each plugin it released" "$out / $subject"; fi

landed clip-leak plugins/clip/skills/clip/notes.md "As Examplia said."
before="$(ga rev-list --count HEAD)"; out="$(arelease)"
if [ "$(ga rev-list --count HEAD)" = "$before" ] && [[ "$out" == *"plugins/clip/skills/clip/notes.md:1"* ]] && [[ "$out" != *Examplia* ]]; then
  pass "an add-on that names the owner isn't released, nor is anything else"
else fail "an add-on that names the owner isn't released, nor is anything else" "$out"; fi
printf 'As the owner said.\n' > "$AP/skills/clip/notes.md"; ga commit -qam unleak

ga checkout -q -b clip-bump main
sed -i.bak 's/1\.2\.0/1.9.0/' "$AP/.claude-plugin/plugin.json" "$AP/skills/clip/SKILL.md" && find "$AP" -name '*.bak' -delete
ga commit -qam clip-bump
if out="$(acheck)"; then fail "a PR that changes an add-on's version fails" "passed"
else case "$out" in *clip*1.2.0*1.9.0*) pass "a PR that changes an add-on's version fails, and says which and from what to what" ;;
  *) fail "a PR that changes an add-on's version fails, and says which and from what to what" "$out" ;; esac; fi
ga checkout -q main
printf '1.0.0\n' > "$RP/scripts/VERSION"
if out="$(cd "$A" && "$RELEASE" --stamps 2>&1)"; then fail "--stamps fails where one plugin's stamp isn't its plugin.json's" "passed: $out"
else case "$out" in *"plugins/rethread/scripts/VERSION 1.0.0"*) pass "--stamps checks each plugin against its own plugin.json" ;;
  *) fail "--stamps checks each plugin against its own plugin.json" "$out" ;; esac; fi
ga checkout -q -- "$RP/scripts/VERSION"

# A new add-on ships on its merge, though its first manifest releases nothing: it
# is checked for what ships and for its stamps as a release would be.
arelease >/dev/null  # release what waits, so the new add-on is all that is left
ga checkout -q -b add-reel main
mkdir -p "$A/plugins/reel/.claude-plugin" "$A/plugins/reel/skills/reel"
printf '{\n  "name": "reel",\n  "version": "1.0.0"\n}\n' > "$A/plugins/reel/.claude-plugin/plugin.json"
printf -- '---\nname: reel\n---\n\nThis is version 1.0.0. As Examplia said.\n' > "$A/plugins/reel/skills/reel/SKILL.md"
python3 -I - "$A/.claude-plugin/marketplace.json" <<'EOF'
import json, sys
m = json.load(open(sys.argv[1])); m["plugins"].append({"name": "reel", "source": "./plugins/reel"})
open(sys.argv[1], "w").write(json.dumps(m))
EOF
ga add -A && ga commit -qm add-reel && ga checkout -q main && ga merge -q --no-ff -m "Merge add-reel" add-reel
out="$(arelease)"; status=$?
if [ "$status" != 0 ] && [[ "$out" == *"plugins/reel/skills/reel/SKILL.md:5"* ]]; then
  pass "a new add-on that names the owner is refused on the run after its merge"
else fail "a new add-on that names the owner is refused on the run after its merge" "$status: $out"; fi
printf -- '---\nname: reel\n---\n\nThis is version 1.0.0.\n' > "$A/plugins/reel/skills/reel/SKILL.md"; ga commit -qam "reel unleak"
arelease >/dev/null
ga checkout -q -b add-spool main
mkdir -p "$A/plugins/spool/.claude-plugin" "$A/plugins/spool/skills/spool"
printf '{\n  "name": "spool",\n  "version": "1.0.0"\n}\n' > "$A/plugins/spool/.claude-plugin/plugin.json"
printf -- '---\nname: spool\n---\n\nThis is version 1.2.0.\n' > "$A/plugins/spool/skills/spool/SKILL.md"
python3 -I - "$A/.claude-plugin/marketplace.json" <<'EOF'
import json, sys
m = json.load(open(sys.argv[1])); m["plugins"].append({"name": "spool", "source": "./plugins/spool"})
open(sys.argv[1], "w").write(json.dumps(m))
EOF
ga add -A && ga commit -qm add-spool && ga checkout -q main && ga merge -q --no-ff -m "Merge add-spool" add-spool
before="$(ga rev-list --count HEAD)"; out="$(arelease)"; status=$?
if [ "$status" != 0 ] && [ "$(ga rev-list --count HEAD)" = "$before" ] && [[ "$out" == *"plugins/spool/skills/spool/SKILL.md 1.2.0"* ]]; then
  pass "a new add-on whose stamps disagree is refused, and nothing is written"
else fail "a new add-on whose stamps disagree is refused, and nothing is written" "$status: $out"; fi

# --- each plugin's last release, as a zip Upload plugin takes (#22) ----------------
# bin/release --zips <dir> writes <name>-<version>.zip for each listed plugin at the
# commit that set its version: the folder as git tracks it there, under one
# top-level folder named for the plugin, checked for what ships first.
Z="$T/zips"; gz() { git -C "$Z" -c user.name=t -c user.email=t@t "$@"; }
ZR="$Z/plugins/rethread"; ZC="$Z/plugins/clip"
mkdir -p "$ZR/.claude-plugin" "$ZR/skills/save" "$ZR/scripts" "$ZC/.claude-plugin" "$ZC/skills/clip" "$ZC/scripts" "$Z/.claude-plugin"
printf '{\n  "plugins": [\n    {"name": "rethread", "source": "./plugins/rethread"},\n    {"name": "clip", "source": "./plugins/clip"}\n  ]\n}\n' > "$Z/.claude-plugin/marketplace.json"
printf '{\n  "name": "rethread",\n  "version": "2.0.0"\n}\n' > "$ZR/.claude-plugin/plugin.json"
printf -- '---\nname: save\n---\n\nThis is version 2.0.0.\n' > "$ZR/skills/save/SKILL.md"; printf '2.0.0\n' > "$ZR/scripts/VERSION"
printf '{\n  "name": "clip",\n  "version": "1.0.0"\n}\n' > "$ZC/.claude-plugin/plugin.json"
printf -- '---\nname: clip\n---\n\nThis is version 1.0.0. Zorblat made it.\n' > "$ZC/skills/clip/SKILL.md"
printf '#!/usr/bin/env bash\necho run\n' > "$ZC/scripts/run"; chmod +x "$ZC/scripts/run"
git init -q -b main "$Z" && gz add -A && gz commit -qm start
gz checkout -q -b clip-one main && printf 'one\n' > "$ZC/skills/clip/notes.md" && gz add -A && gz commit -qm clip-one \
  && gz checkout -q main && gz merge -q --no-ff -m "Merge clip-one" clip-one
(cd "$Z" && "$RELEASE" >/dev/null 2>&1)
released="$(gz rev-parse HEAD)"
# A change since the release isn't in its zip, and nor is a file git doesn't track.
gz checkout -q -b clip-two main && printf 'unreleased\n' > "$ZC/skills/clip/later.md" && gz add -A && gz commit -qm clip-two \
  && gz checkout -q main && gz merge -q --no-ff -m "Merge clip-two" clip-two
printf 'debris\n' > "$ZR/skills/save/untracked.md"
# inzip <zip>: each entry, then each plugin.json's version and each executable file.
inzip() { python3 -I - "$1" <<'EOF'
import json, sys, zipfile
z = zipfile.ZipFile(sys.argv[1])
for i in z.infolist():
    print(i.filename)
    if i.filename.endswith(".claude-plugin/plugin.json"):
        print("version", json.loads(z.read(i))["version"])
    if (i.external_attr >> 16) & 0o111 and not i.is_dir():
        print("executable", i.filename)
EOF
}
zips() { (cd "$Z" && "$RELEASE" --zips "$1" 2>&1); }
out="$(zips "$T/out")"; status=$?
if [ "$status" = 0 ] && [ "$(cd "$T/out" && ls | xargs)" = "clip-1.1.0.zip rethread-2.0.0.zip" ]; then
  pass "--zips writes one zip per listed plugin, named with the plugin and the version it released"
else fail "--zips writes one zip per listed plugin, named with the plugin and the version it released" "$status: $out / $(ls "$T/out" 2>&1 | xargs)"; fi
clip="$(inzip "$T/out/clip-1.1.0.zip" 2>&1)"
if [ "$(printf '%s\n' "$clip" | grep -v '/$' | grep -v ' ' | cut -d/ -f1 | sort -u)" = "clip" ] \
  && printf '%s\n' "$clip" | grep -qx 'clip/.claude-plugin/plugin.json' && printf '%s\n' "$clip" | grep -qx 'version 1.1.0'; then
  pass "a zip holds the plugin under one top-level folder named for it, with its plugin.json at that version"
else fail "a zip holds the plugin under one top-level folder named for it, with its plugin.json at that version" "$clip"; fi
if printf '%s\n' "$clip" | grep -qx 'clip/skills/clip/notes.md' && ! printf '%s\n' "$clip" | grep -q 'later.md'; then
  pass "a zip is the plugin at its release, without what merged since"
else fail "a zip is the plugin at its release, without what merged since" "$clip"; fi
if printf '%s\n' "$clip" | grep -qx 'executable clip/scripts/run'; then pass "a zip keeps a script's executable bit"
else fail "a zip keeps a script's executable bit" "$clip"; fi
if ! inzip "$T/out/rethread-2.0.0.zip" | grep -q untracked.md; then pass "a zip holds only what git tracks"
else fail "a zip holds only what git tracks" "$(inzip "$T/out/rethread-2.0.0.zip")"; fi
case "$out" in *"clip 1.1.0 $released "*"clip-1.1.0.zip"*) pass "--zips says each plugin, version and release commit it wrote a zip of" ;;
  *) fail "--zips says each plugin, version and release commit it wrote a zip of" "$out" ;; esac
if [[ "$out" == *"rethread-2.0.0.zip true"* ]] && [[ "$out" == *"clip-1.1.0.zip false"* ]]; then
  pass "--zips says Rethread's is the Latest, and an add-on's isn't"
else fail "--zips says Rethread's is the Latest, and an add-on's isn't" "$out"; fi
if [ -z "$(gz status --porcelain -- . ':!plugins/rethread/skills/save/untracked.md')" ] && [ "$(gz rev-parse HEAD)" = "$(gz rev-parse main)" ]; then
  pass "--zips changes nothing in the repository"
else fail "--zips changes nothing in the repository" "$(gz status --porcelain)"; fi
# The names grow when the owner adds a project, so each zip is checked again.
out="$(BRAIN_NAMES="$(printf 'Examplia\nZorblat')" zips "$T/leaked")"; status=$?
if [ "$status" != 0 ] && [ ! -e "$T/leaked" ] && [[ "$out" == *"plugins/clip/skills/clip/SKILL.md:5"* ]] && [[ "$out" != *Zorblat* ]]; then
  pass "a release that now names the owner gets no zip, nor does any other, and the refusal says where, not what"
else fail "a release that now names the owner gets no zip, nor does any other, and the refusal says where, not what" "$status: $out"; fi
out="$(BRAIN_NAMES= zips "$T/nameless")"; status=$?
if [ "$status" != 0 ] && [ ! -e "$T/nameless" ] && [[ "$out" == *BRAIN_NAMES* ]]; then
  pass "with no names to check for, no zip is written, and it says why"
else fail "with no names to check for, no zip is written, and it says why" "$status: $out"; fi
rm -f "$ZR/skills/save/untracked.md"
# Given the tags already published with their zip, it writes every release since
# each plugin's newest of those, so a publish that failed before a later release
# still gets its zip, and nothing already published is written again.
(cd "$Z" && "$RELEASE" >/dev/null 2>&1)  # clip 1.2.0, with clip-two
gz checkout -q -b clip-three main && printf 'three\n' > "$ZC/skills/clip/three.md" && gz add -A && gz commit -qm clip-three \
  && gz checkout -q main && gz merge -q --no-ff -m "Merge clip-three" clip-three
(cd "$Z" && "$RELEASE" >/dev/null 2>&1)  # clip 1.3.0
out="$(cd "$Z" && "$RELEASE" --zips "$T/gap" clip-v1.1.0 rethread-v2.0.0 2>&1)"; status=$?
if [ "$status" = 0 ] && [ "$(cd "$T/gap" 2>/dev/null && ls | xargs)" = "clip-1.2.0.zip clip-1.3.0.zip" ] \
  && inzip "$T/gap/clip-1.2.0.zip" | grep -qx 'version 1.2.0' && ! inzip "$T/gap/clip-1.2.0.zip" | grep -q three.md; then
  pass "given what is published, --zips writes each release since, each at its own version, and nothing published"
else fail "given what is published, --zips writes each release since, each at its own version, and nothing published" "$status: $out / $(ls "$T/gap" 2>&1 | xargs)"; fi
out="$(cd "$Z" && "$RELEASE" --zips "$T/none" rethread-v2.0.0 2>&1)"
if [ "$(cd "$T/none" 2>/dev/null && ls | xargs)" = "clip-1.3.0.zip" ]; then
  pass "a plugin with nothing published gets its newest release alone"
else fail "a plugin with nothing published gets its newest release alone" "$out / $(ls "$T/none" 2>&1 | xargs)"; fi
out="$(cd "$Z" && "$RELEASE" --zips "$T/all" clip-v1.3.0 rethread-v2.0.0 2>&1)"; status=$?
if [ "$status" = 0 ] && [ -z "$out" ] && [ -z "$(ls "$T/all" 2>/dev/null)" ]; then pass "with everything published, --zips writes nothing"
else fail "with everything published, --zips writes nothing" "$status: $out"; fi

# --- a plugin whose folder moves is the plugin it was (#65) --------------------------
# As make-video moved from add-ons/ to plugins/: the folder and its listing's source
# change in one PR, the name and version don't. The PR's check finds it at the
# merge-base by its name; on main the move releases nothing and zips nothing already
# published, and its next change is its next minor version.
zcheck() { (cd "$Z" && "$RELEASE" --check main 2>&1); }
zstamps() { (cd "$Z" && "$RELEASE" --stamps 2>/dev/null) | grep -F "$1" | cut -d' ' -f1 | sort -u | xargs; }
gz checkout -q -b move-clip main && mkdir -p "$Z/kit" && gz mv plugins/clip kit/clip
sed -i.bak 's#"./plugins/clip"#"./kit/clip"#' "$Z/.claude-plugin/marketplace.json" && rm "$Z/.claude-plugin/marketplace.json.bak"
gz add -A && gz commit -qm move-clip
ZK="$Z/kit/clip"
out="$(zcheck)"; status=$?
if [ "$status" = 0 ] && [[ "$out" == *"clip plugin's version is 1.3.0, as at the merge-base, where it was at plugins/clip"* ]]; then
  pass "a PR that moves a plugin's folder, its version unchanged, passes, and says where it was"
else fail "a PR that moves a plugin's folder, its version unchanged, passes, and says where it was" "$status: $out"; fi
sed -i.bak 's/1\.3\.0/1.4.0/' "$ZK/.claude-plugin/plugin.json" "$ZK/skills/clip/SKILL.md" && find "$ZK" -name '*.bak' -delete
if out="$(zcheck)"; then fail "a PR that moves a plugin and changes its version fails" "passed"
else case "$out" in *clip*1.3.0*1.4.0*) pass "a PR that moves a plugin and changes its version fails, and says from what to what" ;;
  *) fail "a PR that moves a plugin and changes its version fails, and says from what to what" "$out" ;; esac; fi
gz checkout -q -- kit
sed -i.bak 's/1\.3\.0/1.1.0/' "$ZK/skills/clip/SKILL.md" && rm "$ZK/skills/clip/SKILL.md.bak"
if out="$(zcheck)"; then fail "a moved skill main has that states another version fails" "passed"
else pass "a moved skill main has that states another version fails"; fi
gz checkout -q -- kit
gz checkout -q main && gz merge -q --no-ff -m "Merge move-clip" move-clip
before="$(gz rev-list --count HEAD)"; out="$(cd "$Z" && "$RELEASE" 2>&1)"; status=$?
if [ "$status" = 0 ] && [ "$(gz rev-list --count HEAD)" = "$before" ] && [ "$(zstamps kit/clip)" = "1.3.0" ] \
  && [[ "$out" == *"nothing to release for clip"* ]]; then
  pass "on main, a plugin's move releases nothing"
else fail "on main, a plugin's move releases nothing" "$status: $out / $(zstamps kit/clip)"; fi
out="$(cd "$Z" && "$RELEASE" --zips "$T/moved" clip-v1.3.0 rethread-v2.0.0 2>&1)"; status=$?
if [ "$status" = 0 ] && [ -z "$out" ] && [ -z "$(ls "$T/moved" 2>/dev/null)" ]; then
  pass "a moved plugin's published version gets no zip again"
else fail "a moved plugin's published version gets no zip again" "$status: $out / $(ls "$T/moved" 2>&1 | xargs)"; fi
gz checkout -q -b clip-four main && printf 'four\n' > "$ZK/skills/clip/four.md" && gz add -A && gz commit -qm clip-four \
  && gz checkout -q main && gz merge -q --no-ff -m "Merge clip-four" clip-four
out="$(cd "$Z" && "$RELEASE" 2>&1)"
if [ "$(zstamps kit/clip)" = "1.4.0" ] && [ "$(zstamps plugins/rethread)" = "2.0.0" ]; then
  pass "a moved plugin's next change releases its next minor version"
else fail "a moved plugin's next change releases its next minor version" "$out / clip $(zstamps kit/clip), rethread $(zstamps plugins/rethread)"; fi
out="$(cd "$Z" && "$RELEASE" --zips "$T/after" clip-v1.3.0 rethread-v2.0.0 2>&1)"
if [ "$(cd "$T/after" 2>/dev/null && ls | xargs)" = "clip-1.4.0.zip" ] && inzip "$T/after/clip-1.4.0.zip" | grep -qx 'clip/skills/clip/four.md'; then
  pass "and that release gets its zip, from its new folder"
else fail "and that release gets its zip, from its new folder" "$out / $(ls "$T/after" 2>&1 | xargs)"; fi

# --- the workflow runs it on main, one at a time, and pushes as the deploy key -------
# The main ruleset refuses the built-in token's push and lets deploy keys bypass it
# (#155), so the checkout carries the key and the token only reads. The key is a
# secret of the versioning environment (#160; skills/README.md, The plugin).
WF="$REPO/.github/workflows/release.yml"
if [ -f "$WF" ]; then
  wf="$(cat "$WF")"
  for want in "branches: [main]" "contents: read" "ssh-key: \${{ secrets.RELEASE_DEPLOY_KEY }}" "cancel-in-progress: false" "fetch-depth: 0" "bin/release" "git push origin HEAD:main" "No RELEASE_DEPLOY_KEY secret" "environment: versioning"; do
    case "$wf" in *"$want"*) pass "the release workflow has: $want" ;; *) fail "the release workflow has: $want" "not in $WF" ;; esac
  done
  # The release job holds the deploy key; only the publish job's token may write (#22).
  rjob="$(awk '/^  release:/{on=1} /^  publish:/{on=0} on' "$WF")"
  pjob="$(awk '/^  publish:/{on=1} on' "$WF")"
  case "$rjob" in *"contents: write"*) fail "the release job's token can't push" "contents: write in its job in $WF" ;;
    *) pass "the release job's token can't push" ;; esac
  for want in "needs: release" "contents: write" "ref: main" "fetch-depth: 0" "bin/release --zips \"\$RUNNER_TEMP/zips\" \$published" "secrets.BRAIN_NAMES" \
    'gh release create "$tag" "$zip" --target "$commit"' '--latest="$latest"' 'gh release upload "$tag" "$zip"'; do
    case "$pjob" in *"$want"*) pass "the publish job has: $want" ;; *) fail "the publish job has: $want" "not in its job in $WF" ;; esac
  done
  case "$pjob" in *environment:*|*RELEASE_DEPLOY_KEY*|*--clobber*) fail "the publish job has no deploy key, and never replaces a zip" "in $WF" ;;
    *) pass "the publish job has no deploy key, and never replaces a zip" ;; esac
else fail "a release workflow exists" "missing $WF"; fi
# ...and skills/README.md tells another install to keep the key there too.
if grep -qF 'deployment branches are `main` only' "$REPO/skills/README.md"; then
  pass "skills/README.md says to keep the key in a main-only versioning environment"
else fail "skills/README.md says to keep the key in a main-only versioning environment" "not in skills/README.md"; fi

# --- the tests hold this repository's PRs to it ------------------------------------
if grep -qF 'bin/release" --check' "$REPO/tests/save-skill.sh"; then pass "tests/save-skill.sh fails a PR that changes the version"
else fail "tests/save-skill.sh fails a PR that changes the version" "it doesn't run bin/release --check"; fi

echo
[ "$fails" -eq 0 ] && { echo "all passed"; exit 0; } || { echo "$fails failed"; exit 1; }
