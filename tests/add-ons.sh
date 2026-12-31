#!/usr/bin/env bash
# Checks add-ons (#5, README.md *Add-ons*): each is a plugin of its own under
# plugins/ beside Rethread's (#65), listed in the same marketplace as Rethread's, and installed only by an
# owner who wants it; Rethread's own plugin, the shared rules it carries included,
# names none of them; and an add-on that reads the rethread folder says it needs
# Rethread where Rethread isn't there. tests/release.sh checks that each plugin is
# released on its own, and tests/what-ships.sh that each is checked for what ships.
# Each listed plugin's description is at most 500 characters, which claude.ai's
# marketplace sync requires, and its folder carries the repository's LICENSE.
# Guards: what an install receives: the marketplace listing and each add-on plugin's layout and skills.
#
#   tests/add-ons.sh
set -uo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
fails=0
pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n     %s\n' "$1" "$2"; fails=$((fails+1)); }

# --- each is listed, apart from Rethread's, as a plugin of its own -----------------
# add_ons: "<name> <folder>" for each listed plugin but Rethread's.
add_ons="$(python3 -I -c 'import sys; sys.path.insert(0, sys.argv[1] + "/bin"); import listing
for n, f in listing.add_ons(sys.argv[1]): print(n, f)' "$REPO")"
case "$add_ons" in *"make-video plugins/make-video"*) pass "the marketplace lists make-video as an add-on of its own" ;;
  *) fail "the marketplace lists make-video as an add-on of its own" "listed: $add_ons" ;; esac
layout="$(python3 -I - "$REPO" <<'PY' 2>&1
import json, pathlib, sys
repo = pathlib.Path(sys.argv[1])
sys.path.insert(0, str(repo / "bin"))
import listing
for name, folder in listing.add_ons(repo):
    assert folder == f"plugins/{name}", f"{name} is at {folder}, not plugins/{name}"
    meta = json.loads((repo / folder / ".claude-plugin/plugin.json").read_text())
    assert meta["name"] == name, f"{folder}'s plugin.json names {meta['name']}"
    assert not (repo / folder / "hooks").exists(), f"{name} carries hooks: the house rules are Rethread's"
    assert not (repo / folder / "rules").exists(), f"{name} carries a copy of the rules: it borrows Rethread's"
    skills = sorted(d.name for d in (repo / folder / "skills").iterdir() if d.is_dir())
    assert skills, f"{name} carries no skill"
    for s in skills:
        assert not (repo / "plugins/rethread/skills" / s).exists(), f"Rethread's plugin carries {s} too"
assert sorted(d.name for d in (repo / "plugins").iterdir() if d.is_dir()) == sorted(n for n, _ in listing.plugins(repo)), \
    "a folder in plugins/ isn't listed, or one listed isn't there"
assert sorted(f for _, f in listing.plugins(repo)) == sorted(f"plugins/{n}" for n, _ in listing.plugins(repo)), \
    "a listed plugin isn't at plugins/<its name>"
import subprocess
# What git tracks, not the folder: a pull leaves add-ons/ behind where it holds an untracked file.
assert not subprocess.run(["git", "-C", str(repo), "ls-files", "add-ons"], capture_output=True, text=True).stdout, \
    "git tracks a top-level add-ons/ again: every plugin is under plugins/ (#65)"
PY
)"
if [ -z "$layout" ]; then pass "every listed plugin is under plugins/, each add-on with its skills and no hooks or rules"
else fail "every listed plugin is under plugins/, each add-on with its skills and no hooks or rules" "$layout"; fi

nameless="$(python3 -I - "$REPO" <<'PY' 2>&1
import json, pathlib, sys, tempfile
sys.path.insert(0, sys.argv[1] + "/bin")
import listing
with tempfile.TemporaryDirectory() as d:
    (pathlib.Path(d) / ".claude-plugin").mkdir()
    (pathlib.Path(d) / listing.LISTING).write_text(json.dumps({"plugins": [{"source": "./plugins/x"}]}))
    try:
        listing.plugins(d)
    except ValueError as e:
        print("refused" if "plugins/x" in str(e) else e)
PY
)"
if [ "$nameless" = refused ]; then pass "a listed plugin with no name is an error, not a plugin with an empty one"
else fail "a listed plugin with no name is an error, not a plugin with an empty one" "${nameless:-accepted}"; fi

# --- each listed plugin's description fits claude.ai's limit ---------------------------
# claude.ai's marketplace sync refuses a plugin whose description is over 500
# characters, and keeps the last version it accepted (found 2026-12-13).
long="$(python3 -I - "$REPO" <<'PY' 2>&1
import json, pathlib, sys
repo = pathlib.Path(sys.argv[1])
sys.path.insert(0, str(repo / "bin"))
import listing
listed = {x.get("name"): x for x in json.loads((repo / listing.LISTING).read_text())["plugins"]}
for name, folder in listing.plugins(repo):
    manifest = f"{folder}/.claude-plugin/plugin.json"
    for file, d in ((listing.LISTING, listed[name].get("description", "")),
                    (manifest, json.loads((repo / manifest).read_text()).get("description", ""))):
        if len(d) > 500:
            print(f"{file}: {name}'s description is {len(d)} characters; claude.ai's marketplace sync refuses one over 500 and keeps the last version it accepted")
PY
)"
if [ -z "$long" ]; then pass "every listed plugin's description, in the listing and its plugin.json, is at most 500 characters"
else fail "every listed plugin's description, in the listing and its plugin.json, is at most 500 characters" "$long"; fi

# --- each listed plugin's folder carries the licence -------------------------------------
# An owner who installs a folder, or its release zip, has only what is in it.
unlicensed="$(python3 -I - "$REPO" <<'PY' 2>&1
import pathlib, sys
repo = pathlib.Path(sys.argv[1])
sys.path.insert(0, str(repo / "bin"))
import listing
root = (repo / "LICENSE").read_bytes()
for name, folder in listing.plugins(repo):
    copy = repo / folder / "LICENSE"
    if not copy.is_file():
        print(f"{folder} has no LICENSE")
    elif copy.read_bytes() != root:
        print(f"{folder}/LICENSE differs from the repository's")
PY
)"
if [ -z "$unlicensed" ]; then pass "every listed plugin's folder carries a LICENSE identical to the repository's"
else fail "every listed plugin's folder carries a LICENSE identical to the repository's" "$unlicensed"; fi

# --- Rethread's own plugin names no add-on ---------------------------------------------
# By its plugin's name or a skill's, as a whole word, anywhere in Rethread's folder:
# its skills, its hooks, and its copy of the shared rules.
names="$(while read -r name folder; do
  [ -n "$name" ] || continue
  echo "$name"; for d in "$REPO/$folder"/skills/*/; do basename "$d"; done
done <<<"$add_ons" | sort -u)"
named=""
while IFS= read -r n; do
  [ -n "$n" ] || continue
  hits="$(grep -rnwF -- "$n" "$REPO/plugins/rethread" | sed "s|^$REPO/||")"
  [ -n "$hits" ] && named+="$hits"$'\n'
done <<<"$names"
if [ -z "$named" ]; then pass "Rethread's plugin, the rules it carries included, names no add-on"
else fail "Rethread's plugin, the rules it carries included, names no add-on" "$named"; fi

# --- an add-on says it needs Rethread, and borrows its rules ----------------------------
while read -r name folder; do
  [ -n "$name" ] || continue
  for f in "$REPO/$folder"/skills/*/SKILL.md; do
    rel="${f#"$REPO"/}"
    rules="$(grep -F '**Where its rules are read from.**' "$f")"
    case "$rules" in *read-first*) pass "$rel reads Rethread's rules beside its read-first skill" ;;
      *) fail "$rel reads Rethread's rules beside its read-first skill" "${rules:-no **Where its rules are read from.**}" ;; esac
    needs="$(awk '$0=="## Needs Rethread"{on=1;next} on&&/^## /{exit} on' "$f")"
    for want in "needs Rethread" "do nothing else" "carries the \`rethread\` plugin's \`read-first\` skill"; do
      if grep -qF -- "$want" <<<"$needs"; then pass "$rel, where Rethread isn't there, says: $want"
      else fail "$rel, where Rethread isn't there, says: $want" "not under '## Needs Rethread'"; fi
    done
  done
done <<<"$add_ons"

# --- an owner is told, without an add-on's skills being named ---------------------------
readme="$(awk '$0=="## Add-ons"{on=1;next} on&&/^## /{exit} on' "$REPO/plugins/rethread/rules/README.md")"
for want in "Add-on" "same marketplace" "only if"; do
  if grep -qiF -- "$want" <<<"$readme"; then pass "README.md's Add-ons says: $want"
  else fail "README.md's Add-ons says: $want" "not under '## Add-ons'"; fi
done
# Defined there since the glossary kept seven words (#56).
for want in "An **add-on** is a task skill a project may use, kept as a plugin of its own beside \`rethread\` and offered in the same marketplace" \
            "names no add-on" "an add-on that reads the rethread folder needs \`rethread\`, and says so where \`rethread\` isn't installed"; do
  if grep -qF -- "$want" <<<"$readme"; then pass "README.md's Add-ons defines an add-on: $want"
  else fail "README.md's Add-ons defines an add-on: $want" "not under '## Add-ons'"; fi
done

echo
[ "$fails" -eq 0 ] && { echo "all passed"; exit 0; } || { echo "$fails failed"; exit 1; }
