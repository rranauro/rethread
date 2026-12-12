#!/usr/bin/env bash
# Checks the page that says how rethread works (#37): docs/how-rethread-works.html,
# which bin/how-it-works.py builds from docs/how-rethread-works.md (the words), its
# template docs/how-rethread-works.template.html (the design), GLOSSARY.md (every
# definition on it) and each SKILL.md (each skill and its triggers). Nothing in
# the HTML is edited by hand, so the page can't say what its masters don't.
#
#   tests/how-it-works.sh
set -uo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PAGE=docs/how-rethread-works.html
SRC=docs/how-rethread-works.md
fails=0
pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n     %s\n' "$1" "$2"; fails=$((fails+1)); }
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE

# --- the page is built from what it says it is ------------------------------------
for f in "$PAGE" "$SRC" docs/how-rethread-works.template.html bin/how-it-works.py; do
  if [ -n "$(git -C "$REPO" ls-files -- "$f")" ]; then pass "git tracks $f, so a clone has it"
  else fail "git tracks $f, so a clone has it" "not tracked"; fi
done
out="$(python3 -I "$REPO/bin/how-it-works.py" --check 2>&1)"
if [ $? -eq 0 ]; then pass "the page matches what it is built from"
else fail "the page matches what it is built from" "$out"; fi

# --- it opens from a clone, in a browser, with no server --------------------------
html="$(cat "$REPO/$PAGE" 2>/dev/null)"
if grep -qiE '<(script|link|img|iframe)[^>]+(src|href)=' <<<"$html"; then
  fail "it loads nothing from anywhere else" "$(grep -oiE '<(script|link|img|iframe)[^>]+(src|href)=[^>]*>' <<<"$html" | head -3)"
else pass "it loads nothing from anywhere else"; fi

# --- what someone who opens it finds ----------------------------------------------
finds() { # finds <label> <fixed string>
  if grep -qF -- "$2" <<<"$html"; then pass "it shows $1"; else fail "it shows $1" "not in $PAGE: $2"; fi
}
finds "the roles" 'id="the-roles"'
finds "the kinds of kept knowledge" 'id="what-is-kept"'
finds "how what the work teaches reaches a skill" 'id="what-the-work-teaches"'
finds "what a project and its declaration are" 'id="projects"'
finds "every skill and what each responds to" 'id="skills"'
for kind in conclusion learning source; do
  finds "the lifecycle of a $kind" "class=\"lane\" id=\"lane-$kind\""
done
for col in "Who says yes" "Dated" "Kept in" "Written by" "Ends up" "Replaced by"; do
  n="$(grep -oF -- ">$col</" <<<"$html" | wc -l | tr -d ' ')"
  if [ "$n" = 3 ]; then pass "each kind says: $col"; else fail "each kind says: $col" "found it for $n of 3"; fi
done
# Every skill the repository holds, outside the tests' fixtures, with its own triggers.
# Each as <SKILL.md>, its name and its description as HTML shows it, one per line.
while IFS=$'\t' read -r skill name want; do
  if grep -qF -- "id=\"skill-$name\"" <<<"$html" && grep -qF -- "$want" <<<"$html"; then
    pass "it lists $name with its own triggers"
  else fail "it lists $name with its own triggers" "no card for it, or not its description, from $skill"; fi
done < <(git -C "$REPO" ls-files -- '*/SKILL.md' ':!tests/' | python3 -I -B -c '
# Read as the build reads them, by the one frontmatter reader (#121).
import html, sys
sys.path.insert(0, sys.argv[1] + "/plugins/rethread/scripts")
import frontmatter
for path in sys.stdin.read().split():
    fields, _ = frontmatter.split(open(sys.argv[1] + "/" + path, encoding="utf-8").read())
    fields = fields or {}
    print(path, fields.get("name", ""), html.escape(fields.get("description", ""), quote=False), sep="\t")
' "$REPO")

# --- it names no one ----------------------------------------------------------------
# tests/owner-name.sh checks every tracked file for the owner's name; this checks the
# page's folder for a project's and a home folder, as tests/what-ships.sh checks
# what ships, by the same check.
found="$(python3 -I "$REPO/bin/leaks.py" docs 2>&1)"; status=$?
case "$status:$found" in
  0:) pass "nothing in docs/ names the owner, a developer project or a home folder" ;;
  0:skip*) pass "nothing in docs/ names a home folder"
    printf 'skip names in docs/: %s\n' "${found#skip }" ;;
  *) fail "nothing in docs/ names the owner, a developer project or a home folder" "$found" ;;
esac

# --- it fails when it drifts --------------------------------------------------------
# On a copy of what the page is built from, so nothing here touches the checkout.
# Copied once, then each case starts from a fresh copy of that.
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
(cd "$REPO" && git ls-files -z --cached --others --exclude-standard -- \
  bin docs GLOSSARY.md .claude-plugin plugins/rethread/scripts '*/SKILL.md' ':!tests/' \
  | tar -cf - --null -T -) | (mkdir -p "$TMP/base" && tar -xf - -C "$TMP/base")
fresh() { rm -rf "$TMP/r"; cp -R "$TMP/base" "$TMP/r"; }
build() { python3 -I "$TMP/r/bin/how-it-works.py" "$@" 2>&1; }
refuses() { # refuses <label> <fixed string in its message> [build args]
  local label="$1" says="$2"; shift 2
  local got; got="$(build "$@")"
  if [ $? -ne 0 ] && grep -qF -- "$says" <<<"$got"; then pass "$label"
  else fail "$label" "expected a refusal saying '$says', got: $got"; fi
}

fresh; printf '\nA [[Finding]] is not a word the rules use.\n' >> "$TMP/r/$SRC"
refuses "a term the glossary doesn't define fails the build" "Finding"
fresh; printf '\n<!-- @terms: Owner, Finding -->\n' >> "$TMP/r/$SRC"
refuses "a card for a term the glossary doesn't define fails the build" "Finding"
fresh; printf '\n**Finding**: what the owner found.\n' >> "$TMP/r/$SRC"
refuses "a definition written in the page fails the build" "Finding"
fresh; printf '\nThe [[skill:finder]] skill finds things.\n' >> "$TMP/r/$SRC"
refuses "a skill that doesn't exist fails the build" "finder"
fresh; printf '\n<!-- @nonesuch -->\n' >> "$TMP/r/$SRC"
refuses "a directive the build doesn't know fails it" "nonesuch"

fresh; printf '\nOne more sentence.\n' >> "$TMP/r/$SRC"
refuses "a page that no longer matches its markdown fails the check" "$PAGE" --check
# setup, since the page names no skill it would then fail to build at all.
fresh; rm -r "$TMP/r/plugins/rethread/skills/setup"
refuses "a page listing a skill that is gone fails the check" "$PAGE" --check
fresh; sed -i.bak 's/^description: .*/description: Something else entirely./' "$TMP/r/plugins/rethread/skills/converse/SKILL.md"
refuses "a page giving a skill triggers other than its own fails the check" "$PAGE" --check
fresh; sed -i.bak 's/^\*\*Learning\*\*: Something the owner/**Learning**: Anything the owner/' "$TMP/r/GLOSSARY.md"
refuses "a page whose definitions are not the glossary's fails the check" "$PAGE" --check
fresh; printf '<!-- a change to the design -->\n' >> "$TMP/r/docs/how-rethread-works.template.html"
refuses "a page that no longer matches its template fails the check" "$PAGE" --check

fresh; build >/dev/null
if cmp -s "$TMP/r/$PAGE" "$REPO/$PAGE"; then pass "building it again writes the same page"
else fail "building it again writes the same page" "the rebuilt page differs"; fi

echo
[ "$fails" -eq 0 ] && { echo "all passed"; exit 0; } || { echo "$fails failed"; exit 1; }
