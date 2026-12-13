#!/usr/bin/env bash
# Checks the shared rules the rethread plugin carries (#123): each lives once,
# in its rules/ (#63), which holds nothing of the maintainer's; every rule a
# skill or a carried rule points at is carried; and each skill and each
# project's instructions say where the rules are read from.
#
#   tests/plugin-rules.sh
set -uo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
RULES="$REPO/plugins/rethread/rules"
COWORK=/mnt/skills/plugin-files/rethread/rules/
fails=0
pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n     %s\n' "$1" "$2"; fails=$((fails+1)); }

# --- the plugin carries each shared rule, and the repository's root none -----------
for f in AGENTS.md GLOSSARY.md README.md WIKI.md SOURCES.md INTAKE.md \
         prompts/adding-a-project.md templates/OWNER.md templates/project-INSTRUCTIONS.md templates/project-README.md; do
  if [ -f "$RULES/$f" ]; then pass "the plugin carries $f"
  else fail "the plugin carries $f" "no $RULES/$f"; fi
done
# Each rule lives once (#63): the root's README.md is the repository's front page.
for f in AGENTS.md GLOSSARY.md WIKI.md SOURCES.md INTAKE.md prompts templates; do
  if [ -e "$REPO/$f" ]; then fail "the repository's root has no second $f" "$REPO/$f is there"
  else pass "the repository's root has no second $f"; fi
done

for f in CLAUDE.md DEVELOPING.md skills/README.md bin/brain tests/plugin-rules.sh projects; do
  if [ -e "$RULES/$f" ]; then fail "the plugin doesn't carry $f" "it is the maintainer's, not a shared rule"
  else pass "the plugin doesn't carry $f"; fi
done

# --- what the plugin carries, an owner with only the plugin can use (#162) --------
# An owner who installs only the plugin has no clone: no repository's scripts or
# tests, no git, no worktree. What only the rethread folder's developer can use is in
# DEVELOPING.md and CLAUDE.md, which the plugin doesn't carry. What ships is
# checked.
dev='(^|[^A-Za-z0-9_.-])(bin|tests)/|\bgit (add|checkout|clone|commit|config|diff|fetch|grep|log|ls-files|merge|pull|push|rebase|reset|restore|stash|status|switch)\b|\bclon(e|es|ed|ing)\b|worktree|~/dev\b'
hits="$(cd "$RULES" && find . -type f ! -name .DS_Store -print0 | xargs -0 grep -nHiE -- "$dev")"
if [ -z "$hits" ]; then pass "no carried rule needs a clone, a repository script or test, git, or a worktree"
else fail "no carried rule needs a clone, a repository script or test, git, or a worktree" "$hits"; fi
# The guard catches what #162 took out, so a later edit can't put it back unseen.
for line in 'run `bin/brain backup` first' 'A rethread folder that is a clone of the repository' \
            'a worktree'"'"'s, in a worktree' 'git pull --ff-only' '`git status` shows nothing' 'at `~/dev`' '`tests/projects.sh` passes'; do
  if grep -qiE -- "$dev" <<<"$line"; then pass "the guard catches: $line"
  else fail "the guard catches: $line" "the pattern misses it"; fi
done

# The skills the plugin carries run in both roles, and an owner with only the
# plugin reads them all (#167). The same words are checked, and with them what
# only a session in rethread's repository uses: that repository, its masters,
# and git. Those are checked in the skills alone, since the carried rules still
# name the repository on purpose (AGENTS.md *Where the rules are read from*).
# The repository's own instructions (CLAUDE.md) say the rest there.
repo='(brain|rethread)'"'"'s (own )?repository|\bmasters\b|\bgit tracks?\b'
hits="$(git -C "$REPO" ls-files -z -- 'plugins/rethread/skills/*/SKILL.md' 'add-ons/*/skills/*/SKILL.md' | (cd "$REPO" && xargs -0 grep -nHiE -- "$dev|$repo"))"
if [ -z "$hits" ]; then pass "no skill the plugin carries says what only rethread's repository uses"
else fail "no skill the plugin carries says what only rethread's repository uses" "$hits"; fi
for line in 'in a Claude Code session in rethread'"'"'s repository, the rethread folder `bin/brain where` names' \
            'or, in rethread'"'"'s own repository, its masters' 'or a Code session in rethread'"'"'s own repository' \
            'A clone or a worktree of rethread'"'"'s repository is not the rethread folder' 'or `bin/brain setup` in a clone' \
            'in a file git tracks' 'no clone of its repository' 'an output file or a clone'; do
  if grep -qiE -- "$dev|$repo" <<<"$line"; then pass "the skills' guard catches: $line"
  else fail "the skills' guard catches: $line" "the pattern misses it"; fi
done

# --- what a skill or a carried rule points at is carried --------------------------
# A backticked path that is a tracked file of the repository's, and isn't the
# maintainer's or already in the plugin, is a shared rule, so the plugin carries it.
missing="$(cd "$REPO" && python3 - "$RULES" <<'PY'
import os, re, subprocess, sys
rules = sys.argv[1]
tracked = set(subprocess.run(["git", "ls-files"], capture_output=True, text=True).stdout.split("\n"))
maintainers = ("CLAUDE.md", "skills/", "bin/", "tests/", ".claude/", ".github/", "plugins/")
readers = [p for p in tracked if re.match(r"(plugins/rethread/skills|\.claude/skills)/[^/]+/SKILL\.md$", p)]
readers += [p for p in tracked if p.startswith("plugins/rethread/rules/")]
out = set()
for path in readers:
    text = open(path, encoding="utf-8").read()
    for ref in re.findall(r"`/?([A-Za-z0-9_.-]+(?:/[A-Za-z0-9_.-]+)*)`", text):
        if ref.endswith(".md") and ref in tracked and not ref.startswith(maintainers) and not os.path.isfile(os.path.join(rules, ref)):
            out.add(f"{path} names {ref}")
print("\n".join(sorted(out)))
PY
)"
if [ -z "$missing" ]; then pass "every rule a skill or a carried rule names is carried"
else fail "every rule a skill or a carried rule names is carried" "$missing"; fi

# --- where the rules are read from ------------------------------------------------
section="$(awk '$0=="## Where the rules are read from"{on=1;next} on&&/^## /{exit} on' "$RULES/AGENTS.md")"
if [ -n "$section" ]; then pass "AGENTS.md says where the rules are read from"
else fail "AGENTS.md says where the rules are read from" "no ## Where the rules are read from"; fi
for want in "read-first" "on either host" "plugins/rethread/rules/" "repository" "rethread folder"; do
  if grep -qF -- "$want" <<<"$section"; then pass "AGENTS.md's section names $want"
  else fail "AGENTS.md's section names $want" "not in ## Where the rules are read from"; fi
done
# A Cowork session's host may be the cloud or the Mac (#27), and only the cloud has
# $COWORK. Every host names a skill's own folder, so a skill finds the rules two
# folders up from it, and only AGENTS.md says what that is on a cloud host.
way="two folders up from this skill's folder, in Cowork on either host and in Claude Code alike"
while IFS= read -r f; do
  case "$f" in plugins/rethread/skills/*)
    if grep -qF -- "$way" "$REPO/$f"; then pass "$f finds the rules from its own folder, on either host"
    else fail "$f finds the rules from its own folder, on either host" "no: $way"; fi ;;
  *)
    if grep -qF "read-first" "$REPO/$f"; then pass "$f finds Rethread's rules by its read-first skill, on either host"
    else fail "$f finds Rethread's rules by its read-first skill, on either host" "no read-first"; fi ;;
  esac
  if hits="$(grep -nF -- "/mnt/skills/" "$REPO/$f")"; then fail "$f names no path only one host has" "$hits"
  else pass "$f names no path only one host has"; fi
done < <(git -C "$REPO" ls-files -- 'plugins/rethread/skills/*/SKILL.md' 'add-ons/*/skills/*/SKILL.md' \
           plugins/rethread/rules/INTAKE.md plugins/rethread/rules/templates/project-INSTRUCTIONS.md)

# --- the read-first skill: what a project's Instructions line sends a session to (#27) ---
RF="$REPO/plugins/rethread/skills/read-first/SKILL.md"
for want in "INSTRUCTIONS.md" "content/README.md" "the first one in Context" \
  "## If the rules couldn't be read" "It answers no other request" \
  "**Every later request in this session,**" "instead of an answer" \
  "start a new session in this project" "Then answer what the owner asked, in this same reply"; do
  if grep -qF -- "$want" "$RF" 2>/dev/null; then pass "read-first says: $want"
  else fail "read-first says: $want" "not in $RF"; fi
done

# A session of the rethread folder is one whose instructions send it to the rethread folder's AGENTS.md
# (#167), a Cowork project's or, in Claude Code, curate's (#170): each skill says so
# in the same words, but setup, which runs only where no rethread folder is set up yet, and
# curate and read-first, which are what send a Claude Code session and a Cowork one there.
inbrain="- **In the rethread folder:** a session whose instructions send it to the rethread folder's \`AGENTS.md\`, as a Cowork project's do, and as the \`curate\` skill's do in Claude Code"
while IFS= read -r f; do
  if grep -qF -- "$inbrain" "$REPO/$f"; then pass "$f says a session of the rethread folder is one sent to its AGENTS.md"
  else fail "$f says a session of the rethread folder is one sent to its AGENTS.md" "no: $inbrain"; fi
done < <(git -C "$REPO" ls-files -- 'plugins/rethread/skills/*/SKILL.md' 'add-ons/*/skills/*/SKILL.md' | grep -vE '/(setup|curate|read-first)/')
# A maintainer skill runs only in the repository, so it reads the rules in the
# checkout it works in, never the installed plugin's.
while IFS= read -r f; do
  if grep -qF "plugins/rethread/rules/" "$REPO/$f"; then pass "$f says it reads the checkout's plugins/rethread/rules/"
  else fail "$f says it reads the checkout's plugins/rethread/rules/" "no \"plugins/rethread/rules/\""; fi
done < <(git -C "$REPO" ls-files -- '.claude/skills/*/SKILL.md')

# tests/curator-projects.sh checks the line word for word; this, that it names no host's path.
line="$(grep -F '> Before anything else' "$RULES/prompts/adding-a-project.md")"
if grep -qF -- "/mnt/" <<<"$line"; then fail "a new project's read-first line names no path only one host has" "$line"
else pass "a new project's read-first line names no path only one host has"; fi

echo
if [ "$fails" -eq 0 ]; then echo "plugin rules: every check passed"; exit 0; fi
echo "plugin rules: $fails check(s) failed"; exit 1
