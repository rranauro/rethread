#!/usr/bin/env bash
# Checks that the rethread folder works from a folder named second-brain anywhere on the Mac
# (#93): no tracked file takes it to be at one path, the folder's name is matched
# only through the one list (plugins/rethread/hooks/brain-names), a project's
# work goes through the rethread folder the session found, and setup is written down
# and ends by seeing the house rules refuse something there.
#
#   tests/brain-folder.sh
set -uo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO"
fails=0
pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n     %s\n' "$1" "$2"; fails=$((fails+1)); }
section() { awk -v h="## $2" '$0==h{on=1;next} on&&/^## /{exit} on' "$1"; }
says() { # says <label> <text> <fixed string>
  if grep -qF -- "$3" <<<"$2"; then pass "$1"; else fail "$1" "doesn't say: $3"; fi
}

# --- no tracked file puts the rethread folder at one path ---------------------------------
# Tests may name the old path, to check it is still guarded.
hits="$(git grep -n -E '(~|\$HOME|/Users/[^/ ]+)/dev/second-brain' -- . ':!tests/')"
if [ -z "$hits" ]; then pass "no tracked file takes the rethread folder to be at ~/dev/second-brain"
else fail "no tracked file takes the rethread folder to be at ~/dev/second-brain" "$hits"; fi

# --- the folder's name is matched only through the list ---------------------------
# Docs may say the name. Code that matched it itself would miss a name added to
# the list. The rethread plugin, its name and its own folder, is a different thing.
hits="$(git grep -n -P '(^|[/~"'"'"'])(?<!plugins/)(?<!PLUGIN = ")second-brain(?=$|[/"'"'"'\s)])' -- . ':!*.md' ':!tests/' \
        ':!*.claude-plugin/*' ':!plugins/rethread/hooks/brain-names')"
if [ -z "$hits" ]; then pass "only hooks/brain-names says what a rethread folder is named"
else fail "only hooks/brain-names says what a rethread folder is named" "$hits"; fi

# --- a project's work goes through the rethread folder the session found ------------
cowork="$(section plugins/rethread/rules/AGENTS.md 'For the curator')"
says "AGENTS.md: a project's files are the rethread folder's projects/<name>/" "$cowork" "the rethread folder's \`projects/<name>/\`"
says "AGENTS.md: the first folder is compared with the rethread folder's copies" "$cowork" "compare its \`INSTRUCTIONS.md\` and \`content/README.md\` with"
says "AGENTS.md: a project connecting another rethread folder writes nothing there" "$cowork" "another rethread folder"

# --- setup is written down, and ends with the house rules refusing something -----
setup="$(section plugins/rethread/rules/README.md 'Setting up')"
clone="$(section DEVELOPING.md 'Setting up from a clone')"
says "DEVELOPING.md sets up from a clone, with bin/brain setup" "$clone" "bin/brain setup"
says "and with the plugin's setup skill, for an install with no clone" "$setup" "The plugin's \`setup\` skill"
says "setup: a folder named second-brain, anywhere on the Mac" "$setup" "anywhere on the Mac"
steps="$(section plugins/rethread/README.md 'Setting it up')"
says "the shared README points to the plugin's README for the steps" "$setup" "\`plugins/rethread/README.md\` *Setting it up*"
says "setup ends with house-rules refusing touch -c" "$steps" "touch -c wiki/house-rules-check.md"
says "setup gives the upgrade step for an install that has a rethread folder already" "$steps" "already set up"
says "GLOSSARY.md defines a rethread folder" "$(cat plugins/rethread/rules/GLOSSARY.md)" "**Rethread folder**"

# --- rethread is developed in rethread, under its licence (#178) ----------------
says "DEVELOPING.md clones the rethread folder from rethread" "$clone" "Clone \`rranauro/rethread\`"
says "DEVELOPING.md installs the plugin from rethread's marketplace" "$(cat DEVELOPING.md)" "add \`rranauro/rethread\` as a marketplace"
says "LICENSE is MIT, held by the Rethread contributors" "$(cat LICENSE)" "Copyright (c) 2026 the Rethread contributors"

[ "$fails" -eq 0 ] || { printf '\n%d failed\n' "$fails"; exit 1; }
printf '\nall passed\n'
