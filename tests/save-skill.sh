#!/usr/bin/env bash
# Checks that saving is a carried skill (#61): the rethread plugin in the
# brain's marketplace holds it, it is the one master of the capture rules, it
# names no project, it says which version it is, and the instructions that used
# to name a prompt send every session to it. tests/capture.sh checks the capture
# rules themselves.
#
#   tests/save-skill.sh
set -uo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PLUGIN=plugins/rethread
SKILL=$PLUGIN/skills/save/SKILL.md
fails=0
pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n     %s\n' "$1" "$2"; fails=$((fails+1)); }
has() { # has <file> <label> <fixed string>
  if grep -qF -- "$3" "$REPO/$1"; then pass "$2"; else fail "$2" "not in $1: $3"; fi
}
section() { # section <heading>: the skill's text under "## <heading>", or under a
  # heading given with its own level ("### <heading>"), up to the next ## or deeper heading at
  # that level or above (a "# " line, as in a fenced shell example, never ends one)
  local h="$1"; case "$h" in "#"*) ;; *) h="## $h" ;; esac
  awk -v h="$h" 'BEGIN{n=index(h," ")-1} $0==h{on=1;next} on&&match($0,/^##+ /)&&RLENGTH-1<=n{exit} on' "$REPO/$SKILL" 2>/dev/null
}
under() { # under <label> <heading> <fixed string>: the skill says it in that section
  if grep -qF -- "$3" <<<"$(section "$2")"; then pass "$1"
  else fail "$1" "not under '$2' in $SKILL: $3"; fi
}

# --- the plugin is in the marketplace, and the skill states its version ----------
layout="$(python3 -I - "$REPO" <<'PY' 2>&1
import json, pathlib, re, sys
repo = pathlib.Path(sys.argv[1])
sys.path.insert(0, str(repo / "plugins/rethread/scripts"))
import frontmatter
m = json.loads((repo / ".claude-plugin/marketplace.json").read_text())
p = [x for x in m["plugins"] if x["name"] == "rethread"]
assert p, "marketplace does not list rethread"
assert "version" not in p[0], "the version belongs in plugin.json alone"
root = (repo / p[0]["source"]).resolve()
assert root == (repo / "plugins/rethread").resolve(), f"source is {p[0]['source']}"
meta = json.loads((root / ".claude-plugin/plugin.json").read_text())
assert meta["name"] == "rethread", meta["name"]
assert re.fullmatch(r"\d+\.\d+\.\d+", meta["version"]), meta["version"]
for s in sorted(root.glob("skills/*/SKILL.md")):
    fields, body = frontmatter.split(s.read_text())
    assert fields["name"] == s.parent.name, f"{s.parent.name}: name is not the folder's"
# No skill, Rethread's or an add-on's, picks its own model: whether Cowork honours
# model: in a plugin skill is undocumented, and a skill runs on whichever model the
# conversation has (#33; README.md *Choosing a model*).
for s in sorted([*root.glob("skills/*/SKILL.md"), *repo.glob("add-ons/*/skills/*/SKILL.md")]):
    fields, body = frontmatter.split(s.read_text())
    assert "model" not in fields, f"{s.relative_to(repo)}: names a model in its frontmatter"
# Its hooks run in every session on the account: tests/house-rules.sh holds them
# to Cowork's tools for the Mac, and to a Claude Code curator's (#122, #171).
PY
)"
if [ -z "$layout" ]; then pass "the marketplace lists the plugin, each skill is named for its folder, and none names a model"
else fail "the marketplace lists the plugin, each skill is named for its folder, and none names a model" "$layout"; fi

# bin/release, which writes the stamps, is the one definition of them: every
# skill's "This is version" line and the scripts' stamp, which a rethread folder's
# copy is checked by (#121), state plugin.json's version. A PR leaves the version
# alone: the release workflow sets it on main after the merge, so two PRs open at
# once never take the same number (#136). --check compares it with the merge-base,
# so a branch behind a release passes, and lets a skill the PR adds state an older
# version, which the next release restamps. With no origin/main, every stamp must
# agree. tests/release.sh checks bin/release itself.
if git -C "$REPO" merge-base HEAD origin/main >/dev/null 2>&1; then
  if out="$(cd "$REPO" && "$REPO/bin/release" --check origin/main 2>&1)"; then pass "a PR leaves the plugin's version alone, and every stamp agrees"
  else fail "a PR leaves the plugin's version alone, and every stamp agrees" "$out"; fi
elif out="$(cd "$REPO" && "$REPO/bin/release" --stamps 2>&1)"; then pass "its skills and scripts state plugin.json's version"
else fail "its skills and scripts state plugin.json's version" "$out"; fi

# --- it names no project ---------------------------------------------------------
# A skill is general: a project names the skills it uses, never the other way. Only
# the projects git tracks are checked: an owner's own may be called by an ordinary
# word the skills use.
fields() { # fields <key> <file>...: that frontmatter key's value in each file
  python3 -I -c 'import sys; sys.path.insert(0, sys.argv[1]); import frontmatter
for f in sys.argv[3:]: print(frontmatter.split(open(f, encoding="utf-8").read())[0][sys.argv[2]])' "$REPO/plugins/rethread/scripts" "$@"
}
# The only project the repository ships is Intake (#163): its folder's name and
# the name its instructions declare.
names="$( { echo intake; fields name "$REPO/INTAKE.md"; } | sort -u)"
[ "$(wc -l <<<"$names")" -ge 2 ] || fail "the projects' names were read" "$names"
# The hooks and the rules may name Intake, which they guard and hold; the skills may not.
while IFS= read -r n; do
  hits="$(grep -rniwF -- "$n" "$REPO/$PLUGIN/skills")"
  if [ -z "$hits" ]; then pass "the plugin doesn't name the project $n"
  else fail "the plugin doesn't name the project $n" "$hits"; fi
done <<<"$names"
hits="$(grep -rnE '[A-Za-z0-9._-]+@[A-Za-z0-9-]+\.[a-z]+|https?://' "$REPO/$PLUGIN")"
if [ -z "$hits" ]; then pass "the plugin holds no address"; else fail "the plugin holds no address" "$hits"; fi

# --- where it applies, and what it does with no reach ------------------------------
desc="$(fields description "$REPO/$SKILL")"
case "$desc" in
  *"only when the owner names the rethread folder"*) pass "the description keeps it out of sessions outside the rethread folder" ;;
  *) fail "the description keeps it out of sessions outside the rethread folder" "$desc" ;;
esac
case "$desc" in
  *"In any session at all, use it when the owner asks which version"*) pass "the version question is answered in any session" ;;
  *) fail "the version question is answered in any session" "$desc" ;;
esac
under "outside the rethread folder it saves only on the owner's word" "Where this applies" "unless the owner names the rethread folder"
under "outside the rethread folder, a bare request to save isn't the owner's word" "Where this applies" "is not them saying so"
under "outside the rethread folder it leaves filing alone" "Where this applies" "File nothing"
# Outside the rethread folder's sessions, a save is named by the folder's name or
# one of its projects' (#10), and the rule has a subsection of its own.
case "$desc" in
  *'names the rethread folder ("rethread" or "second brain") or one of its projects'*) pass "the description answers to both the rethread folder's names, and its projects', outside it" ;;
  *) fail "the description answers to both the rethread folder's names, and its projects', outside it" "$desc" ;;
esac
under "anywhere else points to how a save is named from outside" "Where this applies" "*Named from outside*"
under "the rethread folder's name saves as before, with Reach's request" "### Named from outside" "the request for the folder under *Reach* included"
under "a project's name counts only where the session already has the folder" "### Named from outside" "among the folders this session already has"
under "a session outside reads nothing of a project but its name" "### Named from outside" "read nothing inside them"
under "a project's name matches ignoring case and hyphens" "### Named from outside" "ignoring case and reading a hyphen as a space"
under "a project's name matches only as whole words" "### Named from outside" "as whole words"
under "a project's name never sends it looking for the folder" "### Named from outside" "Never look for the rethread folder, or ask for it, because a project was named"
under "without the folder, a project's name gets no answer about it" "### Named from outside" "say nothing about the rethread folder"
under "a project's name is confirmed once" "### Named from outside" "\"Save this to the <Project> project in your rethread folder?\""
under "a no writes nothing" "### Named from outside" "A no writes nothing"
under "only a conclusion records the project" "### Named from outside" "only a conclusion records it, as \`project:\`"
under "two folders holding the project: one question, not two" "### Named from outside" "in place of *Reach*'s question"
under "project, thread or conversation alone names nothing" "### Named from outside" "\"project\", \"thread\" or \"conversation\" alone"
under "the no-reach answer stays for the rethread folder's name" "### Named from outside" "\"Not saved\" is the answer only when the rethread folder's name was said"
under "a project's name never asks for the folder in Reach" "Reach" "a project's name never makes this request"
under "from outside, a conclusion's project is the one the owner named" "A conclusion from the conversation" "the project the owner named (*Named from outside*)"
under "with no reach it says not saved, in settled words" "Reach" "Not saved. It is still in this conversation."
under "with no reach it claims nothing else" "Reach" "Claim nothing else"
under "reach back: it asks for the folder" "Reach" "ask for access to it"
under "reach back: it looks again and saves from the conversation" "Reach" "save it from the conversation"
# A session whose own instructions name the rethread folder has it (#167): that is how
# a Code session in rethread's repository finds it, and the skill names no repository.
under "a folder the session's instructions name is one it has" "Reach" "instructions name as the rethread folder"
under "it never makes raw/" "Reach" "Never create \`raw/\`"
# With the Mac's tools but no folder connected, a save asks for the rethread folder
# before it answers (#152): the request comes first in Reach, ahead of the
# no-reach answer, and the description offers "not saved" only after it.
under "with no folder connected, it asks before it answers" "Reach" "Never give the no-reach answer before you have asked"
order="$(section Reach | grep -m1 -F -e "**Ask first.**" -e "**With no reach**")"
case "$order" in
  *"**Ask first.**"*) pass "the request for the folder comes before the no-reach answer" ;;
  *) fail "the request for the folder comes before the no-reach answer" "first in Reach: ${order:-neither}" ;;
esac
case "$desc" in
  *"still can't reach the rethread folder after asking for its folder"*) pass "the description offers not saved only after asking" ;;
  *) fail "the description offers not saved only after asking" "$desc" ;;
esac
# Which folder is the rethread folder (#93): the marker setup writes, not a path or AGENTS.md.
under "the rethread folder is the folder holding RETHREAD.md or BRAIN.md" "Reach" "the one that holds \`RETHREAD.md\` or \`BRAIN.md\` at its top"
under "its name or AGENTS.md doesn't make a folder the rethread folder" "Reach" "Its name, \`AGENTS.md\` or \`raw/\` don't make a folder the rethread folder"
under "with no rethread folder, it asks for the owner's" "Reach" "ask the owner for their rethread folder"
under "with two, it asks which" "Reach" "ask the owner which"
under "with two, it never touches the other" "Reach" "Never read, save or file in the other"
under "a named folder with no marker is said" "Reach" "isn't set up"
under "the names are the one list" "Reach" "plugins/rethread/hooks/brain-names"
# There, CLAUDE.md names it with bin/brain where (tests/filing.sh checks the rule).
# A checkout isn't taken for the rethread folder because it holds no BRAIN.md, the one
# thing Reach takes a folder by: git never tracks one (tests/content.sh too).
if [ -z "$(git -C "$REPO" ls-files -- RETHREAD.md BRAIN.md)" ]; then pass "a checkout holds no marker, so it isn't taken for the rethread folder"
else fail "a checkout holds no marker, so it isn't taken for the rethread folder" "git tracks a marker"; fi
under "it never makes the marker" "Reach" "\`RETHREAD.md\` or \`BRAIN.md\`."
if sed -n '/^## Reach/,/^## /p' "$REPO/$SKILL" | grep -qF "holds both"; then
  fail "the old test of AGENTS.md and raw/ is gone" "Reach still says it"
else pass "the old test of AGENTS.md and raw/ is gone"; fi
under "saved is said only of a file that was seen" "After writing" "before you say it is saved"

# --- one master, which every instruction sends sessions to ---------------------------
stale="$(git -C "$REPO" grep -nF "prompts/capture.md" -- . ':!tests/save-skill.sh')"
if [ -z "$stale" ] && [ ! -e "$REPO/prompts/capture.md" ]; then pass "no second copy: prompts/capture.md is gone, and nothing names it"
else fail "no second copy: prompts/capture.md is gone, and nothing names it" "$(cut -d: -f1,2 <<<"$stale" | tr '\n' ' ')"; fi
copies="$(git -C "$REPO" ls-files -- '*/save/SKILL.md' 'skills/save' '.claude/skills/save')"
if [ "$copies" = "$SKILL" ]; then pass "the save skill has one master"
else fail "the save skill has one master" "tracked: $(echo $copies)"; fi
# Both roles save, so the fallback is in a section both read, not Cowork's alone.
if sed -n '/^## Saving/,/^## /p' "$REPO/AGENTS.md" | grep -qF "$SKILL"; then pass "AGENTS.md sends a session without the skill to the master"
else fail "AGENTS.md sends a session without the skill to the master" "not under ## Saving"; fi
if sed -n '/^## Saving/,/^## /p' "$REPO/AGENTS.md" | grep -qF "fits no project"; then pass "AGENTS.md says where a conclusion that fits no project goes"
else fail "AGENTS.md says where a conclusion that fits no project goes" "not under ## Saving"; fi
for f in AGENTS.md CLAUDE.md README.md; do has "$f" "$f names the save skill" "\`save\` skill"; done

# --- setup says how it gets to every project -----------------------------------------
recipe=prompts/adding-a-project.md
step="$(grep -E '^7\. \*\*Connectors and skills' "$REPO/$recipe")"
case "$step" in
  *rethread*skills/README.md*) pass "setup tells the owner how the plugin's skills get there" ;;
  *) fail "setup tells the owner how the plugin's skills get there" "step 7 of $recipe: $step" ;;
esac
if grep -E '^9\. ' "$REPO/$recipe" | grep -qF "version of the save skill"; then pass "setup's final check asks for the skill's version"
else fail "setup's final check asks for the skill's version" "not in step 9 of $recipe"; fi

# --- one place says how it is installed, updated and checked --------------------------
delivery="$(awk '/^## The plugin/{on=1;next} on&&/^## /{exit} on' "$REPO/skills/README.md")"
for phrase in "Sync automatically" "bin/brain skills" "version of the save skill" "release workflow" "leaves the version alone"; do
  if grep -qF -- "$phrase" <<<"$delivery"; then pass "skills/README.md, The plugin, says: $phrase"
  else fail "skills/README.md, The plugin, says: $phrase" "not under '## The plugin'"; fi
done

echo
[ "$fails" -eq 0 ] && { echo "all passed"; exit 0; } || { echo "$fails failed"; exit 1; }
