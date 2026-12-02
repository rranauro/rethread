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

# --- the terms, as settled on 2026-11-24 (#42, #55, #59, #63), 2026-11-25 (#88), 2026-11-28 (#169), 2026-11-29 (#5) and 2026-11-30 (#16, #17, #22)
G="$REPO/GLOSSARY.md"
if [ -f "$G" ]; then pass "GLOSSARY.md exists"; else fail "GLOSSARY.md exists" "missing"; G=/dev/null; fi
# The wording was settled, so every entry is checked as written: changing or adding
# one means changing it here too, on purpose. So a person's name, or "he" for the
# owner, can't come back into one unseen (#88).
IFS= read -r -d '' pinned <<'TERMS' || true
# Glossary

The words every role uses for the rethread folder's things. Each one means what it says here and nothing else.

**Owner**: The one person a rethread folder serves: whose thinking it keeps, and whose yes its rules ask for. Whoever speaks in one of its sessions is taken to be its owner.
_Avoid_: user (whoever is typing, in any session), client (the owner's customers), the owner's name

**Curator**: A session working on the owner's content for one of the rethread folder's projects, in Cowork or Claude Code.

**Maintainer**: A session changing how rethread runs, in rethread's development repository.
_Avoid_: "Cowork" or "Claude Code" as names for either role.

**Entry**: One file in `wiki/`, covering one topic, written by filing and never by hand.
_Avoid_: note, page, article

**Raw file**: Anything dropped into `raw/`, whatever its kind: something typed, a link, a transcript. Once moved, it is an **archived raw file**. `note-` and `yt-` are filename prefixes, not kinds of thing.
_Avoid_: note, item, capture (capture is the act, not the thing)

**Conclusion**: Something the owner settled in conversation (a decision, a position, or an answer to an open question) and agreed to save as a raw file.
_Avoid_: note, takeaway, learning (that is kept without being settled)

**Learning**: Something the owner took from a source and agreed to keep, without settling what they think or will do about it. It is labelled as learned, names its source, and is dated when the source said it. A later conclusion may settle it.
_Avoid_: takeaway, conclusion, lesson

**Lesson**: Something doing the work taught about how to do it better, that the owner agreed to keep. It belongs to the skill for that work, and carries no client or project details. It is the owner's content, an overlay on the plugin's skill that keeps winning over it across plugin updates until the owner retires it.
_Avoid_: learning (that comes from a source), conclusion

**Source**: A raw file that is neither a conclusion nor a learning: material in someone else's words (a video transcript, an email, a meeting summary, a web page, a dropped file) that the owner saved for a reason. Its claims are dated when the source said them, and they go stale.
_Avoid_: note, raw (`raw/` is where it waits, not what it is)

**Distilling**: Cutting one source down around the owner's reason for saving it, with every claim dated when the source said it, into a distilled source. The close of a conversation does it; translate never does.
_Avoid_: translating, filing (a conclusion or a learning is filed, a source is distilled)

**Distilled source**: One file in `sources/`, made by distilling one source. Someone else's claims, never part of the wiki (`SOURCES.md`).
_Avoid_: note, entry (an entry is in `wiki/` and holds what the owner settled or learned)

**Filing**: Putting a conclusion or a learning where it belongs: into the entry it bears on, and, for a conclusion that is a decision, under the project README's *Decisions*.
_Avoid_: translating (a source is distilled, a conclusion or a learning is filed)

**Proposed change**: What filing would write for one conclusion or learning, shown to the owner before anything is written: for each entry, or project's *Decisions*, it would change, the text added, rewritten or removed, with the earlier wording beside the new. Its bookkeeping (frontmatter, index line, *As of* and *Source* lines) follows from it and isn't shown. Filing writes only a proposed change the owner said yes to.
_Avoid_: preview, diff

**Decision**: A choice the owner made between options, with the reason for it. Only a decision goes under a project README's *Decisions* or into a `decision:` atom. A position, an answer or a learning goes into the entry it bears on.
_Avoid_: using "decision" for any conclusion

**Next step**: Something the owner said they want to do or look into inside the rethread folder, with no date to do it by. It stays open, under *Next* in the README of the project it's for, until they say it is done or dropped.
_Avoid_: to-do, action item, task, commitment

**Cowork session**: A conversation in Cowork. Its host is Anthropic's cloud, or, in some desktop apps, the Mac; the client app it was opened from doesn't say which.
_Avoid_: chat session, local session

**Code session**: A Claude Code session, from the Code tab or the terminal. A **Mac Code session** runs on the Mac; a **cloud Code session** runs in Anthropic's cloud, which holds no content.
_Avoid_: Cowork code session

**Client app**: The app and device the owner types into. It never defines a kind of session.
_Avoid_: client (the owner's customers), surface, platform

**Desktop**: The Claude desktop app, as a client app, on the Mac that holds the rethread folder.
_Avoid_: local (say which host instead)

**Host**: Where a session's hooks and its own tools run: the Mac, or Anthropic's cloud.
_Avoid_: environment, "cloud" as the opposite of desktop

**Reach**: Whether a session can use the rethread folder's content on the Mac: **direct** (it runs there), **bridged** (through the open desktop app, to what the owner has allowed) or **none**.
_Avoid_: access, online, connected

**Carried**: Arrives with the session, reach or not, such as an account skill, a plugin with the shared rules in its `rules/` (`AGENTS.md` *Where the rules are read from*), or a project's Instructions line.

**Reached**: Read from the rethread folder, so it needs reach, such as the owner's content, the rethread folder's `scripts/`, or a project's `INSTRUCTIONS.md`.

**Rethread folder**: The folder on the owner's Mac that holds their rethread content. It is named `rethread` or `rethread-<suffix>` (`rethread-studio`, say), or, set up before the rename, `second-brain` or `second-brain-<suffix>`. The owner chooses the name, and may change it within those patterns. It may be anywhere, and it is known by the `RETHREAD.md` or `BRAIN.md` at its top, which setup writes, not by its name or its `AGENTS.md`.
_Avoid_: the brain, brain folder, second brain (positioning only, never the folder's name)

**Release**: The commit on `main` that sets the next version of each plugin the marketplace lists that changed since its own last release, after the change merged. Only the release workflow makes one; a PR never sets a version.

**Release zip**: One plugin at one version, as a zip an owner downloads from the repository's GitHub Releases page and uploads to Claude where the marketplace can't be reached. Each version has one, published after it is set and never replaced.
_Avoid_: release (the commit that sets a version), package, bundle

**Add-on**: A task skill a project may use, as a plugin of its own beside Rethread in the same marketplace, which an owner installs only if they want it. Rethread's own plugin holds its processes and names no add-on. An add-on that reads the rethread folder says it needs Rethread when Rethread isn't there.
TERMS
drift="$(diff <(grep . <<<"$pinned") <(grep . "$G"))"
if [ -z "$drift" ]; then pass "every glossary entry says what was settled"
else fail "every glossary entry says what was settled" "$drift"; fi
# The names come from the glossary itself, so a term added there is checked too.
while IFS= read -r term; do
  elsewhere="$(git -C "$REPO" grep -lE -- "\*\*$term(\*\*(:| —)|:\*\*)" -- . ':!GLOSSARY.md' ':!plugins/rethread/rules' ':!tests/*.sh')"
  if [ -z "$elsewhere" ]; then pass "only GLOSSARY.md defines $term"
  else fail "only GLOSSARY.md defines $term" "also in: $(echo $elsewhere)"; fi
done < <(sed -nE 's/^\*\*([^*]+)\*\*:.*/\1/p' "$G")

# --- every role reaches it ---------------------------------------------------------
# Every Cowork project's Instructions line and CLAUDE.md both say to read
# AGENTS.md first, so a pointer there reaches every role with no project edited.
has AGENTS.md "AGENTS.md points at the glossary" "GLOSSARY.md"
for f in README.md prompts/translate.md plugins/rethread/skills/examine/SKILL.md; do
  has "$f" "$f points at the glossary" "GLOSSARY.md"
done

# --- the maintainer works with the user, and does what the owner asks (#88) --------
has CLAUDE.md "a request about content is the owner's" "A request about content is **the owner's**"
has CLAUDE.md "a request about how rethread runs is the user's" "A request about how rethread runs is **the user's**"
has CLAUDE.md "the maintainer writes tickets, PRs and commits for any install" "**Write this repo's tickets, PRs and commits for any install.**"
has CLAUDE.md "a decision is given by its date" "a decision by its date, not by who made it"
has CLAUDE.md "a criterion is an outcome any install must see" "an outcome any install must see"
has CLAUDE.md "work one machine needs is not a criterion" "a section that isn't criteria"

# --- the kit uses it, and makes no second one -------------------------------------
section="$(sed -n '/^## Working files/,/^## /p' "$REPO/CLAUDE.md")"
case "$section" in
  *'- glossary: `GLOSSARY.md`'*) pass "CLAUDE.md names GLOSSARY.md as the kit's glossary" ;;
  *) fail "CLAUDE.md names GLOSSARY.md as the kit's glossary" "no '- glossary: \`GLOSSARY.md\`' under ## Working files" ;;
esac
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
files=(AGENTS.md CLAUDE.md README.md DEVELOPING.md WIKI.md prompts/*.md templates/*.md plugins/rethread/skills/*/SKILL.md add-ons/*/skills/*/SKILL.md)
hits="$(perl -ne 'print "$ARGV:$.: $_" if /(?<![-\w])notes?(?![-\w])/i; close ARGV if eof' "${files[@]}")"
if [ -z "$hits" ]; then pass "no system instruction file says \"note\""
else fail "no system instruction file says \"note\"" "$hits"; fi
# A project's instructions may say "notes" in its plain sense, for things Cowork
# makes in content/ ("roadmap notes"), but never for an entry or a raw file.
files=(INTAKE.md)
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
    # lines, and the same lines on the page built from it (#37). Each is one line,
    # so taking it out leaves every other line where it was.
    s/^_Avoid_:[^\n]*//mg; s/<p class="avoid">[^\n]*?<\/p>//g;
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
while IFS= read -r f; do files+=("$f"); done < <(git ls-files -- ':!tests' ':!plugins/rethread/rules')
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
# What the plugin carries, the shared rules and its skills; the drift check in
# tests/plugin-rules.sh keeps the rules byte for byte their masters.
carried=()
while IFS= read -r f; do carried+=("$f"); done < <(git ls-files -- plugins/rethread/rules plugins/rethread/skills)
hits="$(role_by_app "${carried[@]}")"
if [ -z "$hits" ]; then pass "no shared rule or carried skill names a role by its app"
else fail "no shared rule or carried skill names a role by its app" "$hits"; fi
# A Cowork session's host is the cloud or, in some desktop apps, the Mac (#24), so
# nothing carried says it runs only in the cloud.
hits="$(grep -nHE -- "Cowork session (runs|is) (only )?in (Anthropic's|the) cloud|It runs in Anthropic's cloud, whichever|A Cowork session has two shells|In Cowork a hook runs in the session's cloud" "${carried[@]/#/$REPO/}" "$REPO/AGENTS.md" "$REPO/GLOSSARY.md" "$REPO/plugins/rethread/hooks/README.md")"
if [ -z "$hits" ]; then pass "no shared rule or carried skill says a Cowork session runs only in the cloud"
else fail "no shared rule or carried skill says a Cowork session runs only in the cloud" "$hits"; fi

# --- translate files only a decision under *Decisions* -----------------------------
conclusions="$(sed -n '/^## Conclusions/,/^## /p' "$REPO/prompts/translate.md" | grep -F "*Decisions*")"
case "$conclusions" in
  *'only if it is a decision** (`GLOSSARY.md` *Decision*)'*) pass "translate files only a decision under *Decisions*" ;;
  *) fail "translate files only a decision under *Decisions*" "no pointer to GLOSSARY.md *Decision* where it files *Decisions*" ;;
esac

echo
[ "$fails" -eq 0 ] && { echo "all passed"; exit 0; } || { echo "$fails failed"; exit 1; }
