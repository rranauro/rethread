#!/usr/bin/env bash
# Checks that rethread's terms are defined once, in GLOSSARY.md, that every
# role reaches it (#42), and that no instruction file names a kind of session by
# a phrase the glossary says to avoid (#55).
#
#   tests/glossary.sh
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

# --- the terms, as settled on 2026-11-24 (#42, #55, #59, #63), 2026-11-25 (#88), 2026-11-28 (#169), 2026-11-29 (#5), 2026-11-30 (#16, #17, #22) and 2026-12-12 (#54, #56)
G="$REPO/plugins/rethread/rules/GLOSSARY.md"
if [ -f "$G" ]; then pass "GLOSSARY.md exists"; else fail "GLOSSARY.md exists" "missing"; G=/dev/null; fi
# The wording was settled, so every entry is checked as written: changing or adding
# one means changing it here too, on purpose. So a person's name, or "he" for the
# owner, can't come back into one unseen (#88).
IFS= read -r -d '' pinned <<'TERMS' || true
# Glossary

The seven words every role uses for what the rethread folder keeps. Each one means what it says here and nothing else. The two roles are in `AGENTS.md` *Two roles*, and the words for where a session runs and what it can reach in `README.md` *Where a session runs*.

**Owner**: The one person a rethread folder serves: whose thinking it keeps, and whose yes its rules ask for. Whoever speaks in one of its sessions is taken to be its owner.
_Avoid_: user (whoever is typing, in any session), client (the owner's customers), the owner's name

**Rethread folder**: The folder on the owner's Mac that holds their rethread content. It is named `rethread` or `rethread-<suffix>` (`rethread-studio`, say), or, set up before the rename, `second-brain` or `second-brain-<suffix>`. The owner chooses the name, and may change it within those patterns. It may be anywhere, and it is known by the `RETHREAD.md` or `BRAIN.md` at its top, which setup writes, not by its name or its `AGENTS.md`.
_Avoid_: the brain, brain folder, second brain (positioning only, never the folder's name)

**Project**: One line of the owner's work, kept in the rethread folder as `projects/<name>/`: its `INSTRUCTIONS.md` says what it is for, what it reads and its boundaries, its `content/` holds its README (its memory) and what is made for it, and its `next/` holds its next steps. The Cowork project is that folder registered in the app. Intake is the project for whatever has no project of its own.
_Avoid_: workspace, space, the Cowork project (when the folder is meant)

**Conversation**: What the owner and one session say to each other, from the first message until the owner stops typing, led by the `converse` skill. A source they bring is saved at once, and what it settles for its own project's README is written as it is settled; entries and next steps are kept only at close, on their yes, and it may be closed more than once.
_Avoid_: thread

**Source**: Material in someone else's words (a video transcript, an email, a meeting summary, a web page, a dropped file) that the owner brings for a reason, saved in `raw/` as they gave it, one file each. Its claims are dated when the source said them, and they go stale. Older ones may be in `archive/`, or cut down in `sources/` (`SOURCES.md`).
_Avoid_: note, raw file, raw (`raw/` is where it is kept, not what it is)

**Entry**: One file in `wiki/`, covering one topic. Each claim in it is tagged as decided by the owner or as said by a named source (`WIKI.md` *Tagging claims*). What a conversation settles, and what the owner takes from a source, are kept only this way, as claims in the entries they bear on, written at close on the owner's yes to the words shown and never by hand (`AGENTS.md` *Writing entries*).
_Avoid_: note, page, article; conclusion, learning or lesson as a kind of thing (say a claim tagged as decided, or one tagged with its source); filing or distilling as a step

**Next step**: Something the owner wants to do or look into, kept at close as one file in its project's `next/` folder. It stays open until they say it is done or dropped, and its file stays as the record.
_Avoid_: to-do, action item, task, commitment
TERMS
drift="$(diff <(grep . <<<"$pinned") <(grep . "$G"))"
if [ -z "$drift" ]; then pass "every glossary entry says what was settled"
else fail "every glossary entry says what was settled" "$drift"; fi
# The names come from the glossary itself, so a term added there is checked too.
while IFS= read -r term; do
  elsewhere="$(git -C "$REPO" grep -lE -- "\*\*$term(\*\*(:| —)|:\*\*)" -- . ':!plugins/rethread/rules/GLOSSARY.md' ':!tests/*.sh')"
  if [ -z "$elsewhere" ]; then pass "only GLOSSARY.md defines $term"
  else fail "only GLOSSARY.md defines $term" "also in: $(echo $elsewhere)"; fi
done < <(sed -nE 's/^\*\*([^*]+)\*\*:.*/\1/p' "$G")
# It defines the seven words every role uses, and only those, in this order (#56).
terms="$(sed -nE 's/^\*\*([^*]+)\*\*:.*/\1/p' "$G" | paste -sd '|' -)"
want='Owner|Rethread folder|Project|Conversation|Source|Entry|Next step'
if [ "$terms" = "$want" ]; then pass "GLOSSARY.md defines exactly the seven terms, in order"
else fail "GLOSSARY.md defines exactly the seven terms, in order" "defines: $terms"; fi

# --- what moved out of it is defined where it is used (#56) ------------------------
# Where a session runs and what it reaches: README.md, beside Setting up.
runs="$(sed -n '/^## Where a session runs$/,/^## /p' "$REPO/plugins/rethread/rules/README.md")"
for w in '**Cowork session**:' '**Code session**:' 'A **Mac Code session**' 'a **cloud Code session**' \
         '**Client app**:' '**Desktop**:' '**Host**:' '**Reach**:' "The \`converse\` skill's *Reach*" '**Carried**:' '**Reached**:'; do
  case "$runs" in *"$w"*) pass "README.md's Where a session runs defines: $w" ;;
    *) fail "README.md's Where a session runs defines: $w" "not under ## Where a session runs" ;; esac
done
if [ "$(grep -n '^## Where a session runs$' "$REPO/plugins/rethread/rules/README.md" | cut -d: -f1)" -lt "$(grep -n '^## Setting up$' "$REPO/plugins/rethread/rules/README.md" | cut -d: -f1)" ] 2>/dev/null
then pass "Where a session runs comes before Setting up"
else fail "Where a session runs comes before Setting up" "missing or out of place in README.md"; fi
has skills/README.md "skills/README.md defines a release" 'A **release** is the commit on `main` that sets the next version'
has skills/README.md "skills/README.md defines a release zip" 'A **release zip** is one plugin at one version'
has plugins/rethread/rules/README.md "README.md's Add-ons defines an add-on" 'An **add-on** is a task skill a project may use'
has plugins/rethread/rules/AGENTS.md "Two roles says neither role is named for an app" 'neither is ever called "Cowork" or "Claude Code"'
# No shared rule, skill or page cites the glossary for a word it no longer defines.
defined="$(sed -nE 's/^\*\*([^*]+)\*\*:.*/\1/p' "$G")"
stale=""
while IFS= read -r hit; do
  term="$(sed -nE 's/.*`GLOSSARY\.md` \*([^*]+)\*.*/\1/p' <<<"$hit")"
  grep -qxF -- "$term" <<<"$defined" || stale+="$hit"$'\n'
done < <(git -C "$REPO" grep -noE '`GLOSSARY\.md` \*[^*]+\*' -- . ':!tests')
if [ -z "$stale" ]; then pass "every \`GLOSSARY.md\` *Term* citation names a term it defines"
else fail "every \`GLOSSARY.md\` *Term* citation names a term it defines" "$stale"; fi

# --- every role reaches it ---------------------------------------------------------
# Every Cowork project's Instructions line and CLAUDE.md both say to read
# AGENTS.md first, so a pointer there reaches every role with no project edited.
has plugins/rethread/rules/AGENTS.md "AGENTS.md points at the glossary" "GLOSSARY.md"
for f in plugins/rethread/rules/README.md plugins/rethread/rules/WIKI.md plugins/rethread/skills/converse/SKILL.md; do
  has "$f" "$f points at the glossary" "GLOSSARY.md"
done

# --- the maintainer works with the user, and does what the owner asks (#88) --------
has CLAUDE.md "a request about content is the owner's" "A request about content is **the owner's**"
has CLAUDE.md "a request about how rethread runs is the user's" "A request about how rethread runs is **the user's**"
has CLAUDE.md "the maintainer writes tickets, PRs and commits for any install" "**Write this repo's tickets, PRs and commits for any install.**"
has CLAUDE.md "a decision is given by its date" "a decision by its date, not by who made it"
has CLAUDE.md "a criterion is an outcome any install must see" "an outcome any install must see"
has CLAUDE.md "work one machine needs is not a criterion" "a section that isn't criteria"

# --- there is no second glossary ------------------------------------------------
stray="$(git -C "$REPO" ls-files -- 'CONTEXT.md' '*/CONTEXT.md')"
if [ -z "$stray" ]; then pass "no second glossary at CONTEXT.md"
else fail "no second glossary at CONTEXT.md" "tracked: $(echo $stray)"; fi

# --- no instruction file uses "note" as a term -------------------------------------
# A wiki file is an entry and a file in raw/ is a raw file. The files that say how
# the rethread folder runs don't use the word at all. The note- prefix and filenames like
# some-note-2026-10-08.md are names, not terms, so a "note" joined to a hyphen or
# a letter is allowed; GLOSSARY.md names "note" only to avoid it.
# Globs expand from the repository root, wherever the script was started.
cd "$REPO" || exit 1
files=(plugins/rethread/rules/AGENTS.md CLAUDE.md plugins/rethread/rules/README.md DEVELOPING.md plugins/rethread/rules/WIKI.md plugins/rethread/rules/prompts/*.md plugins/rethread/rules/templates/*.md plugins/rethread/skills/*/SKILL.md add-ons/*/skills/*/SKILL.md)
hits="$(perl -ne 'print "$ARGV:$.: $_" if /(?<![-\w])notes?(?![-\w])/i; close ARGV if eof' "${files[@]}")"
if [ -z "$hits" ]; then pass "no system instruction file says \"note\""
else fail "no system instruction file says \"note\"" "$hits"; fi
# A project's instructions may say "notes" in its plain sense, for things Cowork
# makes in content/ ("roadmap notes"), but never for an entry or a raw file.
files=(plugins/rethread/rules/INTAKE.md)
hits="$(perl -ne 'print "$ARGV:$.: $_" if /\b(raw|wiki|clean|typed|saved|archived)\s+notes?\b|\bnotes?\s+(in|into|from)\s+`?\/?(raw|wiki|archive)/i; close ARGV if eof' "${files[@]}")"
if [ -z "$hits" ]; then pass "no project instruction file uses \"note\" for an entry or a raw file"
else fail "no project instruction file uses \"note\" for an entry or a raw file" "$hits"; fi

# --- no instruction file names a kind of session by an avoided phrase --------------
# Only the naming of a kind of session is checked: a session is a Cowork session or
# a Code session, never a "local session" or a "chat session". The words alone stay
# as they are ("an Intake chat", "how far it can reach", "the desktop app"), and so
# do the glossary's own "Mac Code session" and "cloud Code session".
session_names() {
  perl -0777 -ne '
    # Between two words: spaces or emphasis, or one line break and the # or > that
    # a comment or a quote repeats on its next line. A blank line ends the phrase.
    BEGIN { $sep = qr/(?:[ \t*`]+|[ \t]*\n[ \t]*(?:[#>]+[ \t]+)?)/ }
    # What the glossary says to avoid names them only to avoid them: its _Avoid_
    # lines, the same advice at the end of a line under Where a session runs in
    # README.md (#56), and the page built from it (#37). Each runs to the end of its
    # line, so taking it out leaves every other line where it was.
    s/_Avoid_:[^\n]*//g; s/<p class="avoid">[^\n]*?<\/p>//g;
    while (/\b((?:chat|local|desktop|platform|online|connected)$sep
                 (?:(?:claude|cowork|mac|code)$sep)*sessions?
             | cloud$sep(?:(?:claude|cowork)$sep)?sessions?
             | cowork${sep}code${sep}sessions?)\b/gix) {
      my ($hit, $line) = ($1, 1 + (substr($_, 0, $-[0]) =~ tr/\n//));
      $hit =~ s/$sep/ /g;
      print "$ARGV:$line: $hit\n";
    }' "$@"
}
avoided='A chat session. Local sessions. A Cowork
code session. A cloud session. A desktop Cowork session. An online session.
A platform session. A connected Mac Code session. A local Claude session.
# a wrapped chat
# session in a script comment
> a wrapped local
> session in a quote
A **local** session.'
allowed='A Cowork session. A Claude Code session. A Mac Code session. A cloud Code session.
An Intake chat. Who can access sessions. A client session. The hook carries it, and the session can reach the host.
## Chat

## Sessions
The local-agent-mode-sessions folder.
_Avoid_: chat session, local session
- **Cowork session**: a conversation in Cowork. _Avoid_: chat session, local session.
<dd>A Cowork session.<p class="avoid"><span>Avoid</span> chat session, local session</p></dd>'
found="$(session_names - <<<"$avoided" | wc -l | tr -d ' ')"
if [ "$found" = 12 ]; then pass "the check finds each avoided name for a session"
else fail "the check finds each avoided name for a session" "found $found of 12"; fi
hits="$(session_names - <<<"$allowed")"
if [ -z "$hits" ]; then pass "the check leaves settled names and ordinary uses alone"
else fail "the check leaves settled names and ordinary uses alone" "$hits"; fi
# Every tracked file but the tests, the glossary included: what it says to avoid
# is left out above. Not only Markdown: what a script prints is read by sessions too.
files=()
while IFS= read -r f; do files+=("$f"); done < <(git ls-files -- ':!tests')
hits="$(session_names "${files[@]}")"
if [ -z "$hits" ]; then pass "no instruction file names a session by an avoided phrase"
else fail "no instruction file names a session by an avoided phrase" "$hits"; fi

# --- a role is named for its job, never for the app it runs in (#169) --------------
# The curator and the maintainer are what a session does, not where it runs, so no
# shared rule and no skill the plugin carries calls either one by an app's name.
# It is a ratchet, not a parser: it catches the phrasings #169 removed and close
# variants, so a new one is judged in review and added here. What an app itself
# does or has (Cowork's shells, a Code session in rethread's repository) is not a
# role, and stays named for the app.
role_by_app() {
  grep -nHE -- 'For Cowork|you'"'"'re in Cowork|(background|instructions) for Cowork|(Write|written) it for Cowork|reader is Cowork|(Cowork|Claude Code)(,| with the user)? (curates|maintains|folds|repeats what it reads|takes one before)|so can Claude Code|Claude Code sessions find their role|\| (Cowork|Claude Code), (day to day|with the user) \||The Cowork thread files' "$@"
}
# What #169 took out, so a later edit can't put it back unseen, and app mechanics
# the rules keep, so the guard is seen to leave them alone.
avoided='If you'"'"'re in Cowork, you'"'"'re the curator: the section *For Cowork* below is yours.
Claude Code sessions find their role in `CLAUDE.md`.
| **Curator** | Cowork, day to day | capture into `raw/`
| **Maintainer** | Claude Code, with the user | change how rethread runs
This file holds what every agent working here shares, plus the instructions for Cowork.
Who does what: Cowork curates content day to day, and Claude Code with the user maintains the system.
**Wiki = background for Cowork. Every claim is dated.**
The wiki'"'"'s main reader is Cowork, not the owner
and Claude Code folds them into the skill when the owner asks.
The Cowork thread files a conclusion into the project'"'"'s README
an Intake chat in Cowork can follow it to set a project up, and so can Claude Code.
No credentials in the wiki. Ever. Cowork repeats what it reads there.
Write it for Cowork, in plain English.'
allowed='In Cowork, take it in a call of its own.
In Claude Code, run the plugin'"'"'s `scripts/copy-scripts` with the rethread folder'"'"'s path.
A Cowork session has two shells. Nothing in Cowork'"'"'s memory.
Filing happens in Cowork and in Claude Code. A Code session in the rethread folder'"'"'s own repository.
"Cowork conversation, saved as a <project> conclusion"'
found="$(role_by_app - <<<"$avoided" | wc -l | tr -d ' ')"
want="$(grep -c . <<<"$avoided")"
if [ "$found" = "$want" ]; then pass "the check finds each role named by its app"
else fail "the check finds each role named by its app" "found $found of $want"; fi
hits="$(role_by_app - <<<"$allowed")"
if [ -z "$hits" ]; then pass "the check leaves what an app itself does alone"
else fail "the check leaves what an app itself does alone" "$hits"; fi
# What the plugin carries: the shared rules and its skills.
carried=()
while IFS= read -r f; do carried+=("$f"); done < <(git ls-files -- plugins/rethread/rules plugins/rethread/skills)
hits="$(role_by_app "${carried[@]}")"
if [ -z "$hits" ]; then pass "no shared rule or carried skill names a role by its app"
else fail "no shared rule or carried skill names a role by its app" "$hits"; fi
# A Cowork session's host is the cloud or, in some desktop apps, the Mac (#24), so
# nothing carried says it runs only in the cloud.
hits="$(grep -nHE -- "Cowork session (runs|is) (only )?in (Anthropic's|the) cloud|It runs in Anthropic's cloud, whichever|A Cowork session has two shells|In Cowork a hook runs in the session's cloud" "${carried[@]/#/$REPO/}" "$REPO/plugins/rethread/hooks/README.md")"
if [ -z "$hits" ]; then pass "no shared rule or carried skill says a Cowork session runs only in the cloud"
else fail "no shared rule or carried skill says a Cowork session runs only in the cloud" "$hits"; fi

# --- only a decision goes into a decision: atom or under *Decisions* --------------
has plugins/rethread/rules/WIKI.md "an entry's decision: atom is only for a decision" 'A `decision:` atom is only for a `decided` claim that is a decision (*Tagging claims* above)'
has plugins/rethread/rules/WIKI.md "WIKI.md defines a decision" '**A decision** is a choice the owner made between options, with the reason for it.'
for f in plugins/rethread/rules/INTAKE.md plugins/rethread/skills/converse/SKILL.md; do
  has "$f" "$f takes what a decision is from WIKI.md" '(`WIKI.md` *Tagging claims*)'
done

echo
[ "$fails" -eq 0 ] && { echo "all passed"; exit 0; } || { echo "$fails failed"; exit 1; }
