#!/usr/bin/env bash
# Checks that a next step is one file in its project's next/ folder (#52), opened only
# at close and closed when the owner says, with the rule stated once in AGENTS.md and
# each role that touches steps pointing at it. And that it has one definition, in
# GLOSSARY.md, close offers what the owner only wants to look into (#17), and
# scripts/next-steps lists the open steps across the projects (#17), the closed
# ones, and makes the page of open steps (#18).
# Intake's closing offer is checked in tests/intake-offer.sh.
# Guards: what an install receives: AGENTS.md *Next steps* and the plugin's next-steps script.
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
agents="$(<"$REPO/plugins/rethread/rules/AGENTS.md")"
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
for part in 'projects/<name>/next/<opened YYYY-MM-DD>-<slug>.md' "status: open" "opened: YYYY-MM-DD" "closed:" \
            '`open`, `done` or `dropped`' "never overwrite a file there" '`projects/intake/next/`' \
            "set -o noclobber; cat > projects/<name>/next/<file>" "A step is opened only at close" \
            "any project, not only the session's own" "in any conversation, that it is done or dropped" \
            "Saying so is the request: there is no second yes" "it is never deleted or moved" \
            "right then runs \`python3 scripts/filing backup\`" "the backup asks for none" \
            "A conversation never closes one because it looks finished" "*Tickets in other repos*" \
            "Writing entries or looking back never opens or closes a step" "dated as they say, never by a guess" \
            "a *Next* item to a README, is a close" "never write a file in \`next/\` outside one, and never a *Next* line in a README at all" \
            "links its file by its full name, date included, as written and read back, or doesn't link it"; do
  says "$section" "AGENTS.md, $rule" "the rule has: $part" "$part"
done
for gone in "next_step:" "Suggested by translate" "## Done or dropped\` holds" "under *Next* in its own project's README"; do
  case "$section" in *"$gone"*) fail "the rule no longer has: $gone" "still in AGENTS.md, $rule" ;;
    *) pass "the rule no longer has: $gone" ;; esac
done
says "$curator" "AGENTS.md, For the curator" "the curator's README rule points at it" "*$rule*"
says "$curator" "AGENTS.md, For the curator" "a project's next/ holds only its next steps" '`next/` holds only its next steps'
roles="$(sed -n '/^## Two roles/,/^## /p' <<<"$agents")"
n="$(grep -cF "a new next step's file in any project's \`next/\` at close, and a step's status when the owner closes one" <<<"$roles")"
[ "$n" -eq 2 ] && pass "the curator and the maintainer may each open a step in any project at close, and close one" \
  || fail "the curator and the maintainer may each open a step in any project at close, and close one" "found in $n rows of AGENTS.md, Two roles"
tickets="$(sed -n '/^## Tickets in other repos/,/^## /p' <<<"$agents")"
says "$tickets" "AGENTS.md, Tickets in other repos" "no ticket's status in a step's file" "not in a next step's file"

# --- the README every project starts from has no steps in it -------------------
for gone in "## Next" "## Done or dropped"; do
  if grep -qxF -- "$gone" "$REPO/plugins/rethread/rules/templates/project-README.md"; then
    fail "the README template has no $gone section" "templates/project-README.md still has it"
  else pass "the README template has no $gone section"; fi
done
has plugins/rethread/rules/templates/project-README.md "the README template points to next/" "../next/"

# --- nothing opens a step but close, and no conclusion carries one -------------------
converse=plugins/rethread/skills/converse/SKILL.md
has $converse "converse points at it" "*$rule*"
has $converse "converse lists the project's open steps" "python3 scripts/next-steps open <name>"
has $converse "a step converse suggests is the owner's to take up" "only if the owner commits to it"
has plugins/rethread/skills/close/SKILL.md "close writes each step as a file in next/" "as a new file in the \`next/\` of the project they chose"
for f in plugins/rethread/skills/converse/SKILL.md plugins/rethread/skills/close/SKILL.md plugins/rethread/rules/INTAKE.md plugins/rethread/rules/AGENTS.md; do
  if grep -qF -- "next_step:" "$REPO/$f"; then fail "$f has no next_step: conclusion" "still in $f"
  else pass "$f has no next_step: conclusion"; fi
done

# --- one definition, in the glossary (#17, #52) ------------------------------------
has plugins/rethread/rules/GLOSSARY.md "the glossary defines a next step" "**Next step**: Something the owner wants to do or look into, kept at close as one file in its project's \`next/\` folder. It stays open until they say it is done or dropped, and its file stays as the record."
says "$section" "AGENTS.md, $rule" "the rule takes its definition from the glossary" '*Next step* (`GLOSSARY.md`)'
case "$section" in
  *"committed the owner to do"*) fail "the rule defines no second next step" "AGENTS.md, $rule still says: committed the owner to do" ;;
  *) pass "the rule defines no second next step" ;;
esac
says "$section" "AGENTS.md, $rule" "work in another repo stays a ticket" "Work in another repo is a ticket there"

# --- close offers what the owner only wants to look into, and writes it as a file -----
close=plugins/rethread/skills/close/SKILL.md
has $close "close offers an action the owner hasn't turned down" "an action the conversation raised that the owner hasn't turned down"
has $close "close offers one they never committed to" "never committed to"
has $close "a summary's closing suggestion counts" "closing suggestion"
has $close "it becomes a step only on their yes, in the project they choose" "the project they choose"
has $close "it is kept as a file in that project's next/, or where the rule says if none fits" "in the \`next/\` of the project they choose, or, where none fits, where \`AGENTS.md\` *Next steps* says"
has $close "close writes each step as a new file in any project" "**Write** each next step as a new file in the \`next/\` of the project they chose, any project"
has $close "a step said to be done or dropped isn't on close's list" "One they said is done or dropped isn't on the list"

# --- the listing (#17, #52) ---------------------------------------------------------
says "$section" "AGENTS.md, $rule" "the rule names the listing" "python3 scripts/next-steps open"
says "$section" "AGENTS.md, $rule" "the rule names one project's listing" "python3 scripts/next-steps open <project>"
says "$section" "AGENTS.md, $rule" "the rule names the closed listing" "python3 scripts/next-steps closed"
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
run closed
is "no projects/: closed is not a failure, and lists nothing" "0:" "$status:$out"

stepfile() { # stepfile <project> <file> <status> <opened> <closed> <title>
  mkdir -p "$B/projects/$1/next"
  printf -- '---\nstatus: %s\nopened: %s\nclosed:%s\n---\n# %s\n\nWhat and why, in the owner'"'"'s words.\n' \
    "$3" "$4" "${5:+ $5}" "$6" > "$B/projects/$1/next/$2"
}
stepfile alpha 2026-11-10-try-the-save-skill.md open 2026-11-10 "" "try the save skill on a link"
stepfile alpha 2026-11-02-read-the-pricing-chapter.md open 2026-11-02 "" "read the pricing chapter"
stepfile alpha 2026-10-01-old-one.md done 2026-10-01 2026-11-20 "an old one, done"
stepfile beta 2026-11-05-compare-the-two-plans.md open 2026-11-05 "" "compare the two plans"
stepfile beta 2026-11-05-compare-the-two-plans-2.md open 2026-11-05 "" "compare them again"
stepfile beta 2026-10-15-let-it-go.md dropped 2026-10-15 2026-11-21 "one let go"
stepfile beta 2026-10-16-same-day.md done 2026-10-16 2026-11-21 "another closed that day"
stepfile intake 2026-11-07-fits-no-project.md open 2026-11-07 "" "one that fits no project"
printf 'not a step at all\n' > "$B/projects/beta/next/notes.txt"   # not .md: reported as not a step file
printf 'x' > "$B/projects/beta/next/.DS_Store"                       # a dot file: not the owner's, left alone
mkdir -p "$B/projects/beta/next/sub"                                  # a folder: not a file, left alone
# Each kind of file in a next/ that can't be read as a step.
mkdir -p "$B/projects/gamma/next"
printf -- '---\nstatus: open\nopened: 2026-11-06\nclosed:\n---\n# caf\xe9\n' > "$B/projects/gamma/next/a-not-utf8.md"
printf '# no frontmatter\n' > "$B/projects/gamma/next/b-no-frontmatter.md"
printf -- '---\nstatus: open\nopened 2026-11-06\n---\n# bad frontmatter\n' > "$B/projects/gamma/next/c-bad-frontmatter.md"
stepfile gamma d-bad-status.md pending 2026-11-06 "" "a status that isn't one"
stepfile gamma e-bad-opened.md open 2026-13-40 "" "an opened date that isn't one"
printf -- '---\nstatus: open\nclosed:\n---\n# no opened date\n' > "$B/projects/gamma/next/f-no-opened.md"
stepfile gamma g-done-no-closed.md done 2026-11-06 "" "done with no closed date"
printf -- '---\nstatus: open\nopened: 2026-11-06\nclosed:\n---\nno title line\n' > "$B/projects/gamma/next/h-no-title.md"
# A README still holding an item under Next, from before steps had files (#52).
mkdir -p "$B/projects/delta/content"
printf '# delta\n\n## Current state\n\n- **Opened 2026-01-01** — not under Next\n\n## Next\n\n<!-- a comment -->\n\n_nothing yet_\n\n- **Opened 2026-11-03** — an old step\n  that goes on\n\n## Done or dropped\n\n- **Opened 2026-01-02, done 2026-01-03** — a closed one\n' \
  > "$B/projects/delta/content/README.md"
mkdir -p "$B/projects/epsilon/content"
printf '# epsilon\n\n## Next\n\n_nothing yet_\n' > "$B/projects/epsilon/content/README.md"  # no next/: fine
mkdir -p "$B/projects/zeta"   # half set up: no README, no next/
# Everything is dated in the past, so anything the listing writes is newer than the mark.
mark="$(mktemp)"
find "$B" -exec touch -t 202001010000 {} +
run open
open_out="$out"; open_status=$status
run open alpha; alpha_out="$out"
run open beta; beta_out="$out"
run closed; closed_out="$out"; closed_status=$status
run closed beta; closed_beta="$out"
written="$(cd "$B" && find . -newer "$mark" -print)"
rm -f "$mark"
is "every open step from every project, with its opened date and project, oldest first, then what isn't one" \
"2026-11-02  alpha  read the pricing chapter
2026-11-05  beta  compare the two plans
2026-11-05  beta  compare them again
2026-11-07  intake  one that fits no project
2026-11-10  alpha  try the save skill on a link

Not listed, so not left out unseen:
beta  projects/beta/next/notes.txt  not a step file: a step is a .md file
delta  projects/delta/content/README.md:13  under Next in its README, not a step file: - **Opened 2026-11-03** — an old step that goes on
gamma  projects/gamma/next/a-not-utf8.md  not readable as a step: could not be read (UnicodeDecodeError)
gamma  projects/gamma/next/b-no-frontmatter.md  not readable as a step: it has no frontmatter
gamma  projects/gamma/next/c-bad-frontmatter.md  not readable as a step: its frontmatter can't be read (line 2: not 'key: value' or '  - item': 'opened 2026-11-06')
gamma  projects/gamma/next/d-bad-status.md  not readable as a step: its status is not open, done or dropped: 'pending'
gamma  projects/gamma/next/e-bad-opened.md  not readable as a step: it has no opened date in the shape YYYY-MM-DD
gamma  projects/gamma/next/f-no-opened.md  not readable as a step: it has no opened date in the shape YYYY-MM-DD
gamma  projects/gamma/next/g-done-no-closed.md  not readable as a step: it is done but has no closed date in the shape YYYY-MM-DD
gamma  projects/gamma/next/h-no-title.md  not readable as a step: it has no title on a '# ' line" "$open_out"
[ "$open_status" -eq 0 ] && pass "listing exits 0" || fail "listing exits 0" "exit $open_status"
is "open names the file in next/ that isn't a .md file, but not a dot file or a folder" \
"2026-11-05  beta  compare the two plans
2026-11-05  beta  compare them again

Not listed, so not left out unseen:
beta  projects/beta/next/notes.txt  not a step file: a step is a .md file" "$beta_out"
is "with a project's name, only that project's open steps, oldest first" \
"2026-11-02  alpha  read the pricing chapter
2026-11-10  alpha  try the save skill on a link" "$alpha_out"
case "$beta_out" in "2026-11-05  beta  compare the two plans
2026-11-05  beta  compare them again"*) pass "one day's steps in one project keep their files' order" ;;
  *) fail "one day's steps in one project keep their files' order" "$beta_out" ;; esac
is "closed: every step done or dropped, newest closed first, with its date, how, project, title and opened date" \
"2026-11-21  dropped  beta  one let go  (opened 2026-10-15)
2026-11-21  done  beta  another closed that day  (opened 2026-10-16)
2026-11-20  done  alpha  an old one, done  (opened 2026-10-01)

Not listed, so not left out unseen:
beta  projects/beta/next/notes.txt  not a step file: a step is a .md file
delta  projects/delta/content/README.md:18  under Done or dropped in its README, not a step file: - **Opened 2026-01-02, done 2026-01-03** — a closed one
gamma  projects/gamma/next/a-not-utf8.md  not readable as a step: could not be read (UnicodeDecodeError)
gamma  projects/gamma/next/b-no-frontmatter.md  not readable as a step: it has no frontmatter
gamma  projects/gamma/next/c-bad-frontmatter.md  not readable as a step: its frontmatter can't be read (line 2: not 'key: value' or '  - item': 'opened 2026-11-06')
gamma  projects/gamma/next/d-bad-status.md  not readable as a step: its status is not open, done or dropped: 'pending'
gamma  projects/gamma/next/e-bad-opened.md  not readable as a step: it has no opened date in the shape YYYY-MM-DD
gamma  projects/gamma/next/f-no-opened.md  not readable as a step: it has no opened date in the shape YYYY-MM-DD
gamma  projects/gamma/next/g-done-no-closed.md  not readable as a step: it is done but has no closed date in the shape YYYY-MM-DD
gamma  projects/gamma/next/h-no-title.md  not readable as a step: it has no title on a '# ' line" "$closed_out"
[ "$closed_status" -eq 0 ] && pass "closed exits 0" || fail "closed exits 0" "exit $closed_status"
is "closed with a project's name: only that project's" \
"2026-11-21  dropped  beta  one let go  (opened 2026-10-15)
2026-11-21  done  beta  another closed that day  (opened 2026-10-16)

Not listed, so not left out unseen:
beta  projects/beta/next/notes.txt  not a step file: a step is a .md file" "$closed_beta"
is "getting the lists writes nothing" "" "$written"
run open nosuch
[ "$status" -ne 0 ] && pass "an unknown project is refused" || fail "an unknown project is refused" "exit $status: $out"
msg="$(cd "$B" && python3 scripts/next-steps open nosuch 2>&1 >/dev/null)"
says "$msg" "next-steps open nosuch" "it says there is no such project" "no project named 'nosuch'"
run closed nosuch
[ "$status" -ne 0 ] && pass "closed refuses an unknown project" || fail "closed refuses an unknown project" "exit $status: $out"
run nonsense
[ "$status" -ne 0 ] && pass "an unknown command is refused" || fail "an unknown command is refused" "$out"
run open alpha beta
[ "$status" -ne 0 ] && pass "two projects at once are refused" || fail "two projects at once are refused" "$out"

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
stepfile zeta 2026-11-12-markup.md open 2026-11-12 "" '<script>alert(1)</script> & </script> "quoted" <img src=x onerror=alert(2)>'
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
body, _, unread_part = listed.partition("Not listed, so not left out unseen:")
steps = [l.split("  ", 2) for l in body.splitlines() if l.strip()]
unread = [l.split("  ", 2) for l in unread_part.splitlines() if l.strip()]
check("the fixture has steps and unreadable items", len(steps) == 6 and len(unread) == 10, listed)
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
check("it says those aren't readable as a step", "Not readable as a step" in page)
check("it says it was made from the next/ folders", "from each project's next/ folder as it was then" in page)
check("a closed step is not on it", "an old one, done" not in page and "one let go" not in page)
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

# --- what the work teaches about rethread is a step for the rethread project (#53) ---
says "$section" "AGENTS.md Next steps" "a step for rethread itself is one for the rethread project" \
  "is a step for the \`rethread\` project, offered at close like any other and kept only on the owner's yes"
says "$section" "AGENTS.md Next steps" "it names the skill and carries no client, personal or project details" \
  "It names the skill by its own name, without a plugin's in front, and carries no client, personal or project details"
says "$section" "AGENTS.md Next steps" "a rethread folder with no projects/rethread/ gets one the first time" \
  "A rethread folder with no \`projects/rethread/\` gets one the first time such a step is kept"
says "$section" "AGENTS.md Next steps" "nothing is read before a skill runs to override it" \
  "nothing in the rethread folder is read before a skill runs to change how it runs"
# --- it stays in the owner's rethread folder, and nothing sends it anywhere (#79) ---
says "$section" "AGENTS.md Next steps" "a step for rethread is the owner's own record" \
  "It is the owner's own record, kept in their rethread folder like any step"
says "$section" "AGENTS.md Next steps" "nothing sends a step for rethread anywhere" \
  "nothing sends it anywhere, and no one else reads it there"
says "$curator" "AGENTS.md For the curator" "the curator says a step for rethread stays in the owner's folder" \
  "kept in the owner's rethread folder"
promised="$(git -C "$REPO" grep -nE "takes (it|them) up|for its maintainer|for the maintainer to take up" -- plugins)"
if [ -z "$promised" ]; then pass "nothing that ships promises the maintainer takes a step up"
else fail "nothing that ships promises the maintainer takes a step up" "$promised"; fi
if grep -qE '^## Lessons' "$REPO/plugins/rethread/rules/AGENTS.md"; then fail "AGENTS.md has no Lessons section" "it still has one"
else pass "AGENTS.md has no Lessons section"; fi
if [ -e "$REPO/plugins/rethread/scripts/lessons" ]; then fail "the plugin carries no lessons script" "plugins/rethread/scripts/lessons is still there"
else pass "the plugin carries no lessons script"; fi

echo
[ "$fails" -eq 0 ] && { echo "all passed"; exit 0; } || { echo "$fails failed"; exit 1; }
