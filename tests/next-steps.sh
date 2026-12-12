#!/usr/bin/env bash
# Checks that a next step the owner settles stays open until they close it (#34): the
# rule is stated once in AGENTS.md, with both item formats and the marked
# suggestion block, and each role that writes a README points at it. And that it
# has one definition, in GLOSSARY.md, close offers what the owner only wants to look
# into, and scripts/next-steps lists every open step across the projects (#17).
# Intake's closing offer is checked in tests/intake-offer.sh.
#
#   tests/next-steps.sh
set -uo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
fails=0
pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n     %s\n' "$1" "$2"; fails=$((fails+1)); }

# has <file> <description> <fixed string>
has() {
  if grep -qF -- "$3" "$REPO/$1"; then pass "$2"
  else fail "$2" "not found in $1: $3"; fi
}

rule="Next steps"
agents="$(<"$REPO/AGENTS.md")"
section="$(sed -n "/^## $rule/,/^## /p" <<<"$agents")"
curator="$(sed -n '/^## For the curator/,/^## /p' <<<"$agents")"

# says <text> <where> <description> <fixed string>
says() {
  case "$1" in
    *"$4"*) pass "$3" ;;
    *) fail "$3" "not in $2: $4" ;;
  esac
}

# --- the rule, once, where every role reads it --------------------------------
n="$(grep -c "^## $rule" <<<"$agents")"
[ "$n" -eq 1 ] && pass "AGENTS.md states the rule once" \
  || fail "AGENTS.md states the rule once" "found $n \"## $rule\" sections"
for part in "- **Opened YYYY-MM-DD** —" "- **Opened YYYY-MM-DD, done YYYY-MM-DD** —" \
            "## Done or dropped" "suggested and not settled by the owner" "**A step for another project**" "*Tickets in other repos*"; do
  says "$section" "AGENTS.md, $rule" "the rule has: $part" "$part"
done
says "$curator" "AGENTS.md, For the curator" "the curator's README rule points at it" "*$rule*"

# --- the README every project starts from has both sections -------------------
has templates/project-README.md "the README template has Next" "## Next"
has templates/project-README.md "the README template has Done or dropped" "## Done or dropped"

# --- examining points at it, and leaves the steps to the owner ----------------------
examine=plugins/rethread/skills/examine/SKILL.md
has $examine "examine points at it" "*$rule*"
has $examine "a step examine suggests is the owner's to take up" "only if the owner commits to it"
has plugins/rethread/skills/close/SKILL.md "close writes a step for another project as a README change" "a next step for it"
lacks_any=$(git -C "$REPO" grep -lF "next_step:" -- AGENTS.md plugins/rethread/skills)
[ -z "$lacks_any" ] && pass "no rule saves a step as a next_step: conclusion" \
  || fail "no rule saves a step as a next_step: conclusion" "$lacks_any"

# --- one definition, in the glossary (#17) ----------------------------------------
has GLOSSARY.md "the glossary defines a next step" "**Next step**: Something the owner said they want to do or look into"
says "$section" "AGENTS.md, $rule" "the rule takes its definition from the glossary" '*Next step* (`GLOSSARY.md`)'
case "$section" in
  *"committed the owner to do"*) fail "the rule defines no second next step" "AGENTS.md, $rule still says: committed the owner to do" ;;
  *) pass "the rule defines no second next step" ;;
esac
says "$section" "AGENTS.md, $rule" "work in another repo stays a ticket" "Work in another repo is a ticket there"

# --- close offers what the owner only wants to look into (#17) ---------------------
close=plugins/rethread/skills/close/SKILL.md
has $close "close offers an action the owner hasn't turned down" "an action the conversation raised that the owner hasn't turned down"
has $close "close offers one they never committed to" "never committed to"
has $close "a summary's closing suggestion counts" "closing suggestion"
has $close "it becomes a step only on their yes, in the project they choose" "the project they choose"

# --- the listing (#17) --------------------------------------------------------------
says "$section" "AGENTS.md, $rule" "the rule names the listing" "python3 scripts/next-steps open"
scripts="$(sed -n '/^## Scripts/,/^## /p' <<<"$agents")"
says "$scripts" "AGENTS.md, Scripts" "Scripts names the listing" '`next-steps`'

B="$(mktemp -d)"
trap 'rm -rf "$B"' EXIT
bash "$REPO/plugins/rethread/scripts/copy-scripts" "$B" >/dev/null
run() { out="$(cd "$B" && python3 scripts/next-steps "$@" 2>/dev/null)"; status=$?; }  # what it lists, not its notices
is() { # is <label> <expected> <actual>
  if [ "$2" = "$3" ]; then pass "$1"; else fail "$1" "expected:
$2
     got:
$3"; fi
}

run open
is "no projects/ is not a failure, and lists nothing" "0:" "$status:$out"

readme() { # readme <project> <text of its Next section>
  mkdir -p "$B/projects/$1/content"
  printf '# %s\n\n## Current state\n\n- **Opened 2026-01-01** — not under Next, so not a step\n\n## Next\n\n%s\n## Done or dropped\n\n- **Opened 2026-01-02, done 2026-01-03** — a closed one\n' "$1" "$2" \
    > "$B/projects/$1/content/README.md"
}
readme alpha '<!-- Next and Done or dropped: see AGENTS.md "Next steps". -->

- **Opened 2026-11-10** — try the save skill
  on a link
- **Opened 2026-11-02** – read the pricing chapter
Pick the first question to settle

> **Suggested by translate 2026-11-20, not settled by the owner:** revisit the
> outline once the draft is in.
'
readme beta '_nothing yet_
'
readme gamma '- **Opened 2026-11-05** - compare the two plans
  <!-- - **Opened 2026-10-01** — an old step, commented out -->
  > **Suggested by translate 2026-11-21, not settled by the owner:** a suggestion
  > indented under a step
- Request the figures (no date)
  for the second year
'
mkdir -p "$B/projects/epsilon/content"
printf '## Next\n\n- **Opened 2026-11-06** \xe2\x80\x94 caf\xe9\n' > "$B/projects/epsilon/content/README.md"  # not UTF-8
mkdir -p "$B/projects/delta"   # half set up: no README yet
# Everything is dated in the past, so anything the listing writes is newer than the mark.
mark="$(mktemp)"
find "$B" -exec touch -t 202001010000 {} +
run open
written="$(cd "$B" && find . -newer "$mark" -print)"
rm -f "$mark"
is "every open step from every project, with its project and opened date, oldest first" \
"2026-11-02  alpha  read the pricing chapter
2026-11-05  gamma  compare the two plans
2026-11-10  alpha  try the save skill on a link

Under Next but not readable as a step, so not listed:
alpha  projects/alpha/content/README.md:14  Pick the first question to settle
epsilon  projects/epsilon/content/README.md  could not be read (UnicodeDecodeError), so its steps aren't listed
gamma  projects/gamma/content/README.md:13  - Request the figures (no date) for the second year" "$out"
[ "$status" -eq 0 ] && pass "listing exits 0" || fail "listing exits 0" "exit $status"
case "$out" in *"Suggested by translate"*|*"revisit the"*|*"outline once"*|*"indented under"*|*"commented out"*) fail "a translate suggestion is never listed as a step" "$out" ;;
  *) pass "a translate suggestion is never listed as a step" ;; esac
is "getting the list writes nothing" "" "$written"
run nonsense
[ "$status" -ne 0 ] && pass "an unknown command is refused" || fail "an unknown command is refused" "$out"

# --- the page (#18) -------------------------------------------------------------------
says "$section" "AGENTS.md, $rule" "the rule names the page" "python3 scripts/next-steps page"
says "$section" "AGENTS.md, $rule" "the rule says where the page is" '`next-steps.html` at the top of the rethread folder'
says "$section" "AGENTS.md, $rule" "the page is never published or uploaded" "never publish it as an artifact, upload it, attach it or stage it"
says "$section" "AGENTS.md, $rule" "no page where the session can't reach the folder" "can't reach the rethread folder or run the script, make no page"
says "$section" "AGENTS.md, $rule" "the page is made only on request" "Make it only when the owner asks"

E="$(mktemp -d)"
bash "$REPO/plugins/rethread/scripts/copy-scripts" "$E" >/dev/null
out="$(cd "$E" && python3 scripts/next-steps page 2>/dev/null)"; status=$?
is "no projects/: the page is not a failure, and none is made" "0::no" "$status:$out:$([ -e "$E/next-steps.html" ] && echo yes || echo no)"
rm -rf "$E"

# A step whose text would be markup if it weren't escaped.
readme zeta '- **Opened 2026-11-12** — <script>alert(1)</script> & </script> "quoted"
<img src=x onerror=alert(2)>
'
run open; listed="$out"
mark="$(mktemp)"
find "$B" -exec touch -t 202001010000 {} +
run page
written="$(cd "$B" && find . -newer "$mark" -print | sort)"
rm -f "$mark"
[ "$status" -eq 0 ] && pass "page exits 0" || fail "page exits 0" "exit $status"
is "page writes next-steps.html at the top of the rethread folder, and nothing else" ".
./next-steps.html" "$written"
says "$out" "page's output" "page prints where the page is" "$B/next-steps.html"
results="$(python3 - "$B/next-steps.html" "$listed" <<'PY'
import html, re, sys
page, listed = open(sys.argv[1], encoding="utf-8").read(), sys.argv[2]
def check(label, ok, why=""):
    print(("ok   " if ok else "FAIL ") + label + ("" if ok else "\n     " + why))
body, _, unread_part = listed.partition("Under Next but not readable as a step, so not listed:")
steps = [l.split("  ", 2) for l in body.splitlines() if l.strip()]
unread = [l.split("  ", 2) for l in unread_part.splitlines() if l.strip()]
check("the fixture has steps and unreadable items", len(steps) == 4 and len(unread) == 4, listed)
rows = re.findall(r'<tr class="step"[^>]*>.*?</tr>', page)
check("the page has one row per step open lists", len(rows) == len(steps), f"{len(rows)} rows, {len(steps)} steps")
for (day, project, text), row in zip(steps, rows):
    want = f'<td class="day">{day}</td><td class="project">{html.escape(project)}</td><td>{html.escape(text)}</td>'
    check(f"the page has, in open's order: {day} {project} {text}", want in row, row)
    check(f"its row carries its date and project for the filters: {day} {project}",
          f'data-day="{day}" data-project="{html.escape(project)}"' in row, row)
urows = re.findall(r'<tr class="unread"[^>]*>.*?</tr>', page)
check("the page has one marked row per item open can't read", len(urows) == len(unread), f"{len(urows)} rows")
for (project, where, text), row in zip(unread, urows):
    check(f"the page has, marked as not a step: {project} {where}",
          all(html.escape(x) in row for x in (project, where, text)), row)
check("it says those aren't readable as a step", "not readable as a step" in page)
check("it says the date filter leaves those alone", "the date filter does not" in page)
check("the page says when it was made", re.search(r"Made \d{4}-\d{2}-\d{2} at \d{2}:\d{2}", page) is not None)
for project in sorted({s[1] for s in steps} | {u[0] for u in unread}):
    check(f"a filter for project {project}",
          f'<input type="checkbox" name="project" value="{html.escape(project)}" checked>' in page)
check("two date filters", 'type="date" id="after"' in page and 'type="date" id="before"' in page)
check("it loads nothing from elsewhere",
      not re.search(r"(src|href)\s*=\s*[\"']?\s*(https?:)?//|@import|url\(|https?://", page, re.I),
      str(re.findall(r".{20}(?:https?://|@import|url\().{20}", page)))
check("one script, its own", page.count("<script>") == 1 and page.count("</script>") == 1,
      f"{page.count('<script>')} <script>, {page.count('</script>')} </script>")
check("a step's markup is escaped", "&lt;script&gt;alert(1)&lt;/script&gt; &amp; &lt;/script&gt; &quot;quoted&quot;" in page)
check("and never raw", "alert(1)" not in page.replace("&lt;script&gt;alert(1)", "")
      and "<img" not in page, "")
check("it has no button that changes anything", "<form" in page and "action=" not in page and "method=" not in page)
PY
)"
printf '%s\n' "$results"
fails=$((fails + $(grep -c '^FAIL' <<<"$results")))
[ -n "$results" ] || fail "the page was checked" "the check printed nothing"

echo
[ "$fails" -eq 0 ] && { echo "all passed"; exit 0; } || { echo "$fails failed"; exit 1; }
