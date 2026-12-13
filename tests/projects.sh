#!/usr/bin/env bash
# Checks that every project declares what its Cowork project needs: each folder
# under projects/ has an INSTRUCTIONS.md whose frontmatter carries the keys the
# new-project skill fills in (README.md, "/projects"). A folder Cowork made with
# nothing in it, or one whose declaration is missing a key, is reported.
#
# A project's instructions hold only what is its own (#83). What every project
# shares is stated once, so one that repeats it is reported: eight words in a row
# of AGENTS.md, a folder every project has, or a skill the plugin carries to every
# session. A rule put in other words isn't caught.
#
# Only INSTRUCTIONS.md is read, never content/. Git tracks nothing under projects/
# (#163): Intake's instructions are the shared rule INTAKE.md, checked here as
# Intake's folder would be. An install's projects are its rethread folder's, the one
# bin/brain where names (#140), and are checked there; where it names none, that
# check is skipped. Intake's folder there, with no INSTRUCTIONS.md, is checked
# against the plugin's rules/INTAKE.md, as Intake's are read (AGENTS.md, For the curator).
#
# Each skill a project uses is declared as `<name>: <home>`, read by
# bin/skills.py: a home is `content` or who maintains it, two projects may not
# give one skill two masters, and `repo`, a home no longer, is reported with what
# to give instead (DEVELOPING.md, Skills; #64).
# Guards: what an install receives: INTAKE.md and the project declarations the shipped recipe asks for.
#
#   tests/projects.sh            check INTAKE.md and the rethread folder's projects/
#   tests/projects.sh <dir>      check another projects directory
set -uo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PROJECTS="${1:-}"
BRAIN_PROJECTS=""
if [ $# -eq 0 ]; then
  if brain="$("$REPO/bin/brain" where 2>/dev/null)"; then
    [ -d "$brain/projects" ] && BRAIN_PROJECTS="$brain/projects" || printf 'skip %s\n' "the rethread folder's projects: it has no projects/ yet"
  else printf 'skip %s\n' "the rethread folder's projects: bin/brain where names no rethread folder for this clone"; fi
fi
FIX="$REPO/tests/fixtures/projects"
T="$(mktemp -d)"
trap 'rm -rf "$T"' EXIT
fails=0
pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n     %s\n' "$1" "$2"; fails=$((fails+1)); }

# Prints one line per problem, "<folder>: <problem>", for each folder directly
# in <dir>; <root> is the folder a tracked skill's master is under, <shared> the
# file that states what every project shares, and <intake>, if given, Intake's
# instructions, read for Intake's folder when it holds none. A check that fails to
# run prints a problem line too, so it can never read as a pass.
check_dir() { # check_dir <dir> <root> <shared> [<intake>]
  python3 -I - "$1" "$REPO/bin" "$2" "$3" "${4:-}" <<'PY' || echo "check: did not run"
import pathlib, re, sys
d, bin_dir, root = pathlib.Path(sys.argv[1]), sys.argv[2], pathlib.Path(sys.argv[3])
sys.path.insert(0, bin_dir)
import skills, frontmatter  # skills.py puts the plugin's scripts/, where frontmatter is, on the path
# Where a rethread folder is, by the house rules' own rule and list (#93).
sys.path.insert(0, str(pathlib.Path(bin_dir).parent / "plugins/rethread/hooks"))
import brain

RUN = 8  # words in a row that make a copy of a shared rule
def words(text):
    return re.findall(r"[a-z0-9']+", text.lower())
def runs(ws):
    return [tuple(ws[i:i + RUN]) for i in range(len(ws) - RUN + 1)]
shared = set(runs(words(pathlib.Path(sys.argv[4]).read_text(encoding="utf-8"))))
assert shared, "nothing to compare with"

carried = {name for name, _, _ in skills.carried(root)}  # every listed plugin's, an add-on's included (#5)
homes = {}  # skill name -> {where it is maintained: [folders declaring it]}

TEXT = ["name", "description"]
LISTS = ["mounts", "connectors", "skills"]
for p in sorted(x for x in d.iterdir() if x.is_dir()):
    f = p / "INSTRUCTIONS.md"
    if not f.is_file() and sys.argv[5] and p.name == brain.INTAKE:
        f = pathlib.Path(sys.argv[5])
    if not f.is_file():
        print(f"{p.name}: no INSTRUCTIONS.md, so nothing declares what its Cowork project needs")
        continue
    try:
        fields, body = frontmatter.split(f.read_text(encoding="utf-8"))
    except frontmatter.FrontmatterError as e:
        print(f"{p.name}: frontmatter doesn't parse: {e}")
        continue
    if fields is None:
        print(f"{p.name}: INSTRUCTIONS.md has no frontmatter declaration")
        continue
    for k in TEXT:
        if not isinstance(fields.get(k), str) or not fields[k]:
            print(f"{p.name}: '{k}' is missing or empty")
    if fields.get("account_memory") not in ("on", "off"):
        print(f"{p.name}: 'account_memory' must be on or off")
    for k in LISTS:
        if not isinstance(fields.get(k), list):
            print(f"{p.name}: '{k}' is missing or not a list (use [] for none)")
    ws, start = words(body), None
    for i, run in enumerate(runs(ws) + [None]):  # each copied stretch, once and whole
        if run in shared and start is None:
            start = i
        elif run not in shared and start is not None:
            print(f"{p.name}: copies a rule every project shares: \"{' '.join(ws[start:i + RUN - 1])}\"")
            start = None
    if "/mnt/skills/" in body:  # the template before #27 sent a session there for the shared rules (#39)
        print(f"{p.name}: names /mnt/skills/, a place for the shared rules the plugin no longer uses; "
              "put the template's *Where the rules are* in its place (AGENTS.md, A project's instructions)")
    mounts = fields.get("mounts")
    for m in mounts if isinstance(mounts, list) else []:
        # The two every project has, wherever the rethread folder is (#93).
        if brain.below(m.rstrip("/")) in ([], ["projects", p.name.lower()]):
            print(f"{p.name}: mounts lists {m}, which every project has; list only the folders beyond those")
    declared = fields.get("skills")
    for item in declared if isinstance(declared, list) else []:
        parsed = skills.parse_item(item)
        if not parsed:
            print(f"{p.name}: skill '{item}' must say where it is maintained, as '<name>: <home>'")
            continue
        name, home = parsed
        if home == "plugin" or name in carried:
            print(f"{p.name}: skill '{name}' is the plugin's, which carries its skills to every project; list only the skills beyond those")
            continue
        if home == "repo":  # retired with skills/ (#64)
            print(f"{p.name}: skill '{name}': `repo` is no longer a home: give `content`, with its master in "
                  f"projects/{p.name}/content/skills/{name}/, or who maintains it")
            continue
        master = skills.master_dir(root, p, name, home)
        homes.setdefault(name, {}).setdefault(str(master or home), []).append(p.name)
    for k, v in fields.items():
        for item in v if isinstance(v, list) else [v]:
            if "://" in item:
                print(f"{p.name}: '{k}' holds a URL; name a connector by its type and keep specifics in content/")
for name, by_home in homes.items():
    if len(by_home) > 1:
        for home, folders in by_home.items():
            for folder in folders:
                print(f"{folder}: skill '{name}' is maintained at {home} here but elsewhere at {', '.join(h for h in by_home if h != home)}; a skill has one master")
PY
}

# --- every real project declares ------------------------------------------------
if [ -n "$PROJECTS" ]; then
  out="$(check_dir "$PROJECTS" "$REPO" "$REPO/plugins/rethread/rules/AGENTS.md" "$REPO/plugins/rethread/rules/INTAKE.md")"
  if [ -z "$out" ]; then pass "every folder in $PROJECTS declares its Cowork project"
  else fail "every folder in $PROJECTS declares its Cowork project" "$out"; fi
else
  # Intake's folder, empty, as bin/brain setup makes it: its declaration is INTAKE.md.
  mkdir -p "$T/intake-only/intake"
  out="$(check_dir "$T/intake-only" "$REPO" "$REPO/plugins/rethread/rules/AGENTS.md" "$REPO/plugins/rethread/rules/INTAKE.md")"
  if [ -z "$out" ]; then pass "INTAKE.md declares Intake's Cowork project"
  else fail "INTAKE.md declares Intake's Cowork project" "$out"; fi
  rm -rf "$T/intake-only"
fi
if [ -n "$BRAIN_PROJECTS" ]; then
  out="$(check_dir "$BRAIN_PROJECTS" "$REPO" "$REPO/plugins/rethread/rules/AGENTS.md" "$REPO/plugins/rethread/rules/INTAKE.md")"
  if [ -z "$out" ]; then pass "every folder in the rethread folder's projects/ declares its Cowork project"
  else fail "every folder in the rethread folder's projects/ declares its Cowork project" "$out"; fi
fi

# --- what they share, stated once -------------------------------------------------
# The line pasted into each Cowork project reads AGENTS.md, so a rule there reaches
# every project with nothing in the project to say so.
section() { awk -v h="## $1" '$0==h{on=1;next} on&&/^## /{exit} on' "$REPO/plugins/rethread/rules/AGENTS.md"; }
cowork="$(section "For the curator")"
shared() { # shared <label> <fixed string>
  if grep -qF -- "$2" <<<"$cowork"; then pass "AGENTS.md says it for every project: $1"
  else fail "AGENTS.md says it for every project: $1" "not under ## For the curator: $2"; fi
}
shared "read the project's instructions" "\`projects/<name>/INSTRUCTIONS.md\`"
shared "read its README" "\`projects/<name>/content/README.md\`"
shared "read the wiki's index" "\`wiki/INDEX.md\`"
shared "read what the project's own Reading section lists" "read each file it lists at the start too"
shared "open only the entries that bear on the conversation" "Open the entries that bear on the conversation, not all of them"
shared "weigh a claim by its date" "Weigh a claim by its date"
shared "what a project makes goes in content/" "Things you make go in its \`content/\`"
shared "content/ may hold personal details" "it can hold names and other personal details"
shared "nothing that matters stays only in the app's memory" "Don't keep anything that matters only in the app's own memory"
shared "write the README when something is settled" "as soon as a session settles it"
shared "decisions are dated, with the reason" "Decisions go under *Decisions*, dated, with the reason"
shared "the wiki changes only by writing entries" "The wiki changes only by *Writing entries*"
shared "a source stays where it was saved" "stays where it was saved, as the owner gave it: nothing moves, edits or cuts it down"
folders="$(grep -A 2 -F "Every project has these two" "$REPO/plugins/rethread/rules/prompts/adding-a-project.md")"
for f in "1. Your rethread folder's \`projects/<name>\`" "2. Your rethread folder itself"; do
  if grep -qF -- "$f" <<<"$folders"; then pass "the recipe gives every project: $f"
  else fail "the recipe gives every project: $f" "not under 'Every project has these two'"; fi
done

# --- the template holds only what a project may say -------------------------------
template="$REPO/plugins/rethread/rules/templates/project-INSTRUCTIONS.md"
got="$(python3 -I - "$template" "$REPO/plugins/rethread/scripts" <<'PY'
import sys
sys.path.insert(0, sys.argv[2])
import frontmatter
fields, body = frontmatter.split(open(sys.argv[1], encoding="utf-8").read())
print(" ".join(fields), *(k for k in ("mounts", "connectors", "skills") if fields[k] != []))
print("\n".join(l for l in body.splitlines() if l.startswith("## ")))
PY
)"
want="name description account_memory mounts connectors skills
## What this project is for
## Where the rules are"  # where, not what: the rules stay in AGENTS.md (#123)
if [ "$got" = "$want" ]; then pass "the template declares what its own project needs and where the rules are, and nothing shared"
else fail "the template declares what its own project needs and where the rules are, and nothing shared" "$got"; fi
mkdir "$T/new"; sed 's/<on or off>/off/' "$template" > "$T/new/INSTRUCTIONS.md"
out="$(check_dir "$T" "$REPO" "$REPO/plugins/rethread/rules/AGENTS.md")"
if [ -z "$out" ]; then pass "a project made from the template passes"
else fail "a project made from the template passes" "$out"; fi
# One made from the template before #27, which sent a session to a cloud host's path for the rules (#39).
mkdir "$T/old"; mv "$T/new" "$T/old/new"
printf '\nThe rules are at /mnt/skills/plugin-files/rethread/rules/AGENTS.md.\n' >> "$T/old/new/INSTRUCTIONS.md"
out="$(check_dir "$T/old" "$REPO" "$REPO/plugins/rethread/rules/AGENTS.md")"
if grep -q "^new: names /mnt/skills/, a place for the shared rules the plugin no longer uses" <<<"$out"; then
  pass "a project whose instructions name the cloud host's place for the rules is reported"
else fail "a project whose instructions name the cloud host's place for the rules is reported" "${out:-the check found nothing}"; fi

# --- the check itself -----------------------------------------------------------
out="$(check_dir "$FIX/good" "$REPO/tests/fixtures" "$FIX/shared-rules.md")"
if [ -z "$out" ]; then pass "good declarations pass"
else fail "good declarations pass" "$out"; fi
# Problem lines start with the folder's name, so each bad case is matched to its own.
bad="$(check_dir "$FIX/bad" "$REPO/tests/fixtures" "$FIX/shared-rules.md")"
for p in "$FIX"/bad/*/; do
  name="$(basename "$p")"
  if grep -q "^$name: " <<<"$bad"; then pass "bad case $name is caught"
  else fail "bad case $name is caught" "the check found nothing"; fi
done

want="skill-repo-home: skill 'sample-skill': \`repo\` is no longer a home: give \`content\`, with its master in projects/skill-repo-home/content/skills/sample-skill/, or who maintains it"
if grep -qxF -- "$want" <<<"$bad"; then pass "a declaration that gives \`repo\` says what to give instead"
else fail "a declaration that gives \`repo\` says what to give instead" "$(grep '^skill-repo-home: ' <<<"$bad")"; fi

n="$(grep -c '^copies-a-shared-rule: ' <<<"$bad")"
if [ "$n" -eq 2 ]; then pass "every copied stretch is reported, each once"
else fail "every copied stretch is reported, each once" "want 2, got $n"; fi

echo
[ "$fails" -eq 0 ] && { echo "all passed"; exit 0; } || { echo "$fails failed"; exit 1; }
