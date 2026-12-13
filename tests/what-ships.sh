#!/usr/bin/env bash
# Checks that what the plugins ship, each listed plugin's folder and the marketplace listing, names
# neither the owner, one of the rethread folder's projects but Intake, nor a home folder
# (#161), with bin/leaks.py. Its names are the Actions secret BRAIN_NAMES in CI,
# the rethread folder's in a worktree; with neither it checks home folders only and
# says so. bin/release refuses a release by the same check (tests/release.sh).
# Guards: how the plugin is developed and released: bin/leaks.py on what the plugins ship.
#
#   tests/what-ships.sh
set -uo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
fails=0
pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n     %s\n' "$1" "$2"; fails=$((fails+1)); }

# --- this checkout ----------------------------------------------------------------
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE
label="nothing the plugin ships names the owner, a developer project or a home folder"
found="$(python3 -I "$REPO/bin/leaks.py" 2>&1)"; status=$?
case "$status:$found" in
  0:) pass "$label" ;;
  0:skip*) pass "no file the plugin ships names a home folder"
    printf 'skip names in what the plugin ships: %s\n' "${found#skip }" ;;
  *) fail "$label" "say the owner instead, or a placeholder; for an ordinary word, see the top of bin/leaks.py:
$(sed 's/^/       /' <<<"$found")" ;;
esac

# --- the workflows give it the names --------------------------------------------
for wf in tests release; do
  if grep -qF 'BRAIN_NAMES: ${{ secrets.BRAIN_NAMES }}' "$REPO/.github/workflows/$wf.yml"; then
    pass "the $wf workflow gives the check the names secret"
  else fail "the $wf workflow gives the check the names secret" "no BRAIN_NAMES in .github/workflows/$wf.yml"; fi
done

# --- the check itself ------------------------------------------------------------
# On a throwaway brain and a worktree of it, with an owner who is no one.
TMP="$(cd "$(mktemp -d)" && pwd -P)"; trap 'rm -rf "$TMP"' EXIT
M="$TMP/main"; W="$TMP/work"; B="$TMP/second-brain"
export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null
export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t
unset BRAIN_NAMES
P=plugins/rethread
mkdir -p "$M/bin" "$M/$P/.claude-plugin" "$M/$P/hooks" "$M/$P/rules/projects/intake" "$M/.claude-plugin" \
  "$B/projects/acme-shop" "$B/projects/intake" "$B/projects/paper" "$B/projects/.hidden"
cp "$REPO/bin/brain" "$REPO/bin/leaks.py" "$REPO/bin/listing.py" "$M/bin/"
cp "$REPO/$P/hooks/brain.py" "$REPO/$P/hooks/brain-names" "$M/$P/hooks/"
printf 'Intake.\n' > "$M/$P/rules/projects/intake/INSTRUCTIONS.md"
printf '{\n  "name": "p",\n  "author": {\n    "name": "Examplia Ownerby"\n  }\n}\n' > "$M/$P/.claude-plugin/plugin.json"
printf '{\n  "owner": {"name": "Examplia Ownerby"},\n  "plugins": [{"name": "rethread", "author": {"name": "Examplia"}, "source": "./%s"}]\n}\n' "$P" > "$M/.claude-plugin/marketplace.json"
printf 'The owner says so.\n' > "$M/README.md"
git -C "$M" init -q && git -C "$M" add -A && git -C "$M" commit -qm start && git -C "$M" worktree add -q "$W" -b work
printf '# a rethread folder\n' > "$B/BRAIN.md"
sed 's|^\(- \*\*Name:\*\* \).*|\1Examplia Ownerby|' "$REPO/plugins/rethread/rules/templates/OWNER.md" > "$B/OWNER.md"
"$M/bin/brain" where "$B" >/dev/null 2>&1
git -C "$M" config --add brain.notNames paper

leaks() { python3 -I "${1:-$W}/bin/leaks.py" "${@:2}" 2>&1; }
is() { # is <label> <expected> [<dir>]
  local got; got="$(leaks "${3:-$W}")"
  if [ "$got" = "$2" ]; then pass "$1"; else fail "$1" "expected '$2', got '$got'"; fi
}
# in_file <label> <path> <text> <expected>: what it says with one more file.
in_file() {
  mkdir -p "$W/$(dirname "$2")"; printf '%b' "$3" > "$W/$2"
  is "$1" "$4"; rm -f "$W/$2"
}

is "a plugin that names none of them passes, authorship and all" ""
in_file "the owner's name is found, by file and line" $P/skills/s/SKILL.md 'One.\nAs Examplia said.\n' "named $P/skills/s/SKILL.md:2"
out="$(printf 'Examplia Ownerby\n' > "$W/$P/x.md"; leaks)"; rm "$W/$P/x.md"
case "$out" in *xamplia*|*wnerby*) fail "a finding never repeats the name it found" "$out" ;;
  *) pass "a finding never repeats the name it found" ;; esac
in_file "a project's name is found, as a slug has it or not" $P/x.md 'For Acme Shop.\nacme_shop\nAcmeShop\n' "named $P/x.md:1
named $P/x.md:2
named $P/x.md:3"
in_file "Intake's folder, by the plugin's name for it, is the plugin's own" $P/x.md 'projects/intake\n' ''
in_file "a project left out with brain.notNames is fine" $P/x.md 'On paper.\n' ''
in_file "a file's name is found, with the name left out" $P/notes-acme-shop.md 'Nothing.\n' "named $P/notes-….md (the file's name)"
in_file "a folder the plugin adds beside Intake's isn't Intake's" $P/rules/projects/acme-shop/x.md 'Nothing.\n' "named $P/rules/projects/…/x.md (the file's name)"
in_file "the marketplace listing is checked, but for who made it" .claude-plugin/marketplace.json \
  '{\n  "owner": {"name": "Examplia"},\n  "description": "For Examplia."\n}\n' 'named .claude-plugin/marketplace.json:3'
in_file "what doesn't ship isn't checked" docs/x.md 'Examplia at /Users/examplia/x.\n' ''
# Every plugin the listing names ships, an add-on's as much as Rethread's (#5).
printf '{\n  "plugins": [{"name": "rethread", "source": "./%s"}, {"name": "clip", "source": "./plugins/clip"}]\n}\n' "$P" > "$W/.claude-plugin/marketplace.json"
in_file "an add-on the marketplace lists is checked too" plugins/clip/skills/clip/SKILL.md 'For Acme Shop.\n' "named plugins/clip/skills/clip/SKILL.md:1"
in_file "an add-on's home folders are checked too" plugins/clip/x.md 'cd /Users/someone/dev\n' "home plugins/clip/x.md:1"
git -C "$W" checkout -q -- .claude-plugin/marketplace.json
in_file "a folder the marketplace doesn't list isn't checked" plugins/clip/x.md 'For Acme Shop.\n' ''
in_file "a home folder is found, even where it says who made the plugin" $P/.claude-plugin/plugin.json \
  '{\n  "author": {\n    "url": "file:/Users/someone/x"\n  }\n}\n' "home $P/.claude-plugin/plugin.json:3"
in_file "a home folder is found" $P/x.md 'cd /Users/someone/dev\nls /home/someone\n' "home $P/x.md:1
home $P/x.md:2"
in_file "a placeholder home, or a path that isn't one, is fine" $P/x.md \
  'cd /Users/<you>/dev\ncd $HOME/x\nls /Users/$USER/\nls /Users/Shared/x\nsee https://example.com/home/x\nls ~/home/x\n' ''
in_file "a repository given to gh is checked too" $P/x.md 'gh issue list -R Someone/acme-shop\n' "named $P/x.md:1"

# --- where the names come from ------------------------------------------------------
git clone -q "$M" "$TMP/clone"
printf 'See /Users/examplia/x and Examplia.\n' > "$TMP/clone/$P/x.md"
out="$(leaks "$TMP/clone")"; status=$?
if [ "$status" = 1 ] && [ "$out" = "skip BRAIN_NAMES isn't set, and this isn't a worktree, where rethread is developed
home $P/x.md:1" ]; then pass "with no names it says so, and still checks home folders"
else fail "with no names it says so, and still checks home folders" "$status: $out"; fi
rm "$TMP/clone/$P/x.md"
out="$(leaks "$TMP/clone")"; status=$?
if [ "$status" = 0 ]; then pass "a clone with no names passes"; else fail "a clone with no names passes" "$out"; fi
printf 'For Examplia, of Acme Shop.\n' > "$TMP/clone/$P/x.md"
out="$(BRAIN_NAMES=$'Examplia\n\nacme-shop\n' leaks "$TMP/clone")"
if [ "$out" = "named $P/x.md:1" ]; then pass "in CI the names are the BRAIN_NAMES secret's"
else fail "in CI the names are the BRAIN_NAMES secret's" "$out"; fi
rm "$TMP/clone/$P/x.md"
printf 'For Acme Shop.\n' > "$W/$P/x.md"
out="$(BRAIN_NAMES=Someoneelse leaks)"
if [ "$out" = "named $P/x.md:1" ]; then pass "in a worktree the rethread folder's names win over a secret that may be stale"
else fail "in a worktree the rethread folder's names win over a secret that may be stale" "$out"; fi
rm "$W/$P/x.md"

out="$(leaks "$M" --names)"
if [ "$out" = $'Examplia\nOwnerby\nacme-shop' ]; then pass "--names gives the owner's and each project's but Intake's and those left out"
else fail "--names gives the owner's and each project's but Intake's and those left out" "$out"; fi
mv "$B/OWNER.md" "$B/OWNER.md.away"
out="$(leaks "$M" --names)"; status=$?
if [ "$status" != 0 ] && [[ "$out" == *"no OWNER.md"* ]]; then pass "--names with no owner's name fails, so no secret goes without it"
else fail "--names with no owner's name fails, so no secret goes without it" "$status: $out"; fi
mv "$B/OWNER.md.away" "$B/OWNER.md"
out="$(leaks "$TMP/clone" --names)"; status=$?
if [ "$status" != 0 ] && [[ "$out" == *"no rethread folder"* ]]; then pass "--names with no rethread folder fails, and says why"
else fail "--names with no rethread folder fails, and says why" "$status: $out"; fi

# --- bin/brain names stores them as the secret ------------------------------------
mkdir "$TMP/fake"
printf '#!/usr/bin/env bash\n[ "$1" = repo ] && { echo someone/brain; exit; }\nprintf "%%s\\n" "$*" > "%s/gh.args"; cat > "%s/gh.in"\n' "$TMP" "$TMP" > "$TMP/fake/gh"
chmod +x "$TMP/fake/gh"
out="$(PATH="$TMP/fake:$PATH" "$M/bin/brain" names 2>&1)"; status=$?
if [ "$status" = 0 ] && [ "$(cat "$TMP/gh.args")" = "secret set BRAIN_NAMES -R someone/brain" ] && [[ "$out" == *someone/brain* ]] && [ "$(cat "$TMP/gh.in")" = $'Examplia\nOwnerby\nacme-shop' ]
then pass "bin/brain names stores the rethread folder's names as the secret BRAIN_NAMES, and says in which repository"
else fail "bin/brain names stores the rethread folder's names as the secret BRAIN_NAMES, and says in which repository" "$status: $out / $(cat "$TMP/gh.args" 2>/dev/null)"; fi
case "$out" in *xamplia*|*cme*) fail "bin/brain names doesn't print the names" "$out" ;; *) pass "bin/brain names doesn't print the names" ;; esac
rm -f "$TMP/gh.args"
out="$(PATH="$TMP/fake:$PATH" "$TMP/clone/bin/brain" names 2>&1)"; status=$?
if [ "$status" != 0 ] && [ ! -e "$TMP/gh.args" ]; then pass "bin/brain names with no rethread folder stores nothing, and fails"
else fail "bin/brain names with no rethread folder stores nothing, and fails" "$status: $out"; fi

echo
[ "$fails" -eq 0 ] && { echo "all passed"; exit 0; } || { echo "$fails failed"; exit 1; }
