# Translation Prompt

Process only the file you are handed, named on the line `File to process: raw/<file>` below: file it into `/wiki` and its project, check the result, then move it to `/archive`. Leave every other file in `raw/` as it is, whether this run succeeds or fails.

**Wiki = background for the curator. Every claim is dated.** The curator reads the wiki and repeats what it finds as true, so a claim without a date gets quoted long after it stopped being true.

What waits in `raw/` is one of three kinds: a conclusion, a learning or a source (`GLOSSARY.md`). A file named `raw/note-*.md` is a conclusion and `raw/learning-*.md` is a learning (`README.md` *What waits in raw*), and only those two are translate's. The name and the `source:` line must agree: `note-` with `cowork-conversation` or `claude-code-conversation`, `learning-` with `source: learning`. Where they don't, or there is no header, turn the file away: change nothing and report it. Filed by the wrong one, a source's claim would become the owner's position.

## What a run needs

A run relies on nothing its caller did. It needs one file, named as above, and to run `scripts/archive-file` and `python3 scripts/check-wiki`.

**It writes as the owner wants.** Read `OWNER.md` in the rethread folder first: write in its voice preference, and leave out what it says to keep out of the wiki. With no such file, or nothing filled in, file all the same. `OWNER.md` never overrides a rule (`AGENTS.md` *Hard Rules* 7). Name what you left out in your report, and any line of `OWNER.md` you didn't follow.

**A filing run writes nothing outside `/wiki`, `/archive`, `projects/<name>/content/`, and its own backup and lock** (`backups/` and `.filing.lock*`, written by `scripts/filing`). That covers this prompt and the loop around it in `AGENTS.md` *Filing*. It is a rule you follow, because little else enforces it: the house rules refuse some of what breaks it in a curator's session, in Cowork or in Claude Code, and in the maintainer's nothing does. The session that saved the file runs this, in Cowork or Claude Code (decided 2026-11-24, as distilling's limit is). So never edit a file in `raw/` (the move is `scripts/archive-file`'s), `sources/`, or anything git tracks, and leave a project's *Next* to the thread that owns it except as *Conclusions* below says.

If no file was named, or more than one was, stop: say so in your report and change nothing. If a write or a command is refused, stop there and report which.

## Propose, then write

Filing writes only a change the owner has seen and said yes to (`GLOSSARY.md` *Proposed change*). So a run does one of two things, and the session running it says which (`AGENTS.md` *Filing*).

- **Propose** writes nothing, and takes no lock and no backup. Read the file, the entries it bears on and the project's *Decisions*, and work out by the rules below what a run would write. Report that as the proposed change: for each entry it would create or change, and for the project's *Decisions*, the text added, rewritten or removed. Where something already there would be rewritten or removed, give the earlier wording, word for word, beside the new. A learned claim's label changed in another entry is part of it, its earlier label beside the new. Leave out what follows from the text: the frontmatter, the index line, the *As of* line and the `## Source` line. A file this prompt would turn away is reported as turned away, with nothing to approve. Where several files wait, each is proposed in filing order, as if those before it had landed as proposed.
- **Write** runs only after the owner's yes to that proposed change, holding the lock, after the backup. Write the proposed change, and the bookkeeping that follows from it, by the rules below, adding nothing it didn't show, then archive and check as they say. Before writing anything, check every entry, and the project's *Decisions*, that the proposed change names: that the earlier wording shown is still there word for word, and that an entry shown as new still doesn't exist. Where any isn't so, another filing got there first, and the owner never saw what writing now would do. So write nothing for this file: it stays waiting.

A next-step conclusion has no proposed change: show the step itself in its place (open, done or dropped, for which project), as close's list does. *Write* files it with the rest, by the fixed rule in *Conclusions* below.

## Running it again

A run may be repeated on the same file, or on one a previous run stopped partway through. Either way it must leave the wiki, the project's *Decisions* and the archive as a single complete run would. Nothing is added twice.

- **The file is no longer in `raw/`.** It was archived already, or never captured. Report that and change nothing.
- **The file is still waiting.** Before you write, read the entry and the project's *Decisions* it bears on. Where what this file says is already there, including a `## Source` line naming the path `bash scripts/archive-file --name-only` gives for it, an earlier run got that far: leave it, add what is missing, and finish by archiving.

## What an entry is

`WIKI.md` defines a finished entry and `wiki/INDEX.md`, and `GLOSSARY.md` defines the words this prompt uses. Read both before you write, and write every entry and index line as it says. This prompt says only how a run gets there.

## Rules

- Merge into existing entries, never overwrite blindly. Read the entry first.
- Refresh the frontmatter of every entry you create or merge into: add questions and atoms for what was merged, rewrite the summary if what the entry says changed, and bring `date` up to date as `WIKI.md` says.
- Add or refresh the index line of every entry you create or merge into, in the same run: rewrite the clause if what the entry says has changed, and set `updated` to today's date.
- Move the file from `/raw` to `/archive` with `scripts/archive-file` (see below). Never delete.
- A ticket in another repo is recorded as `AGENTS.md` *Tickets in other repos* says, even where the file states its status.
- If the file holds a credential, key or token, leave it out of the wiki as `WIKI.md` says, and flag it in your report.

## Conclusions

A conclusion carries `source: cowork-conversation` or `source: claude-code-conversation`. It is already distilled, so file it rather than distil it again.

- **Keep the owner's wording**, and date it by the date the owner decided: the file's `date:` line. It is never marked stale for its age.
- **The wiki entry it bears on:** merge it in. Say where it came from in the entry's *As of* line: "Cowork conversation, saved as a <project> conclusion" or "Claude Code conversation, saved as a <project> conclusion". The two are handled the same way otherwise.
- **The project's *Decisions*, only if it is a decision** (`GLOSSARY.md` *Decision*); any other conclusion goes only into the entry. Record a decision in `projects/<name>/content/README.md` for the project named in its `project:` line. The session that settled it may have listed it there already, in its own words. If that decision is already in the list, merge into that item anything the conclusion adds, such as a reason it lacks or a correction, and leave its date and its place in the list as they are. Otherwise, add it as one more item at the top of the existing list, dated, with its reason, and with no blank line before or after it, so the list stays one list.

**A next-step conclusion** (one with a `next_step:` line) is the exception: the owner opened or closed a next step for another project. It is project state, not knowledge, so it goes into the README of the project in its `project:` line and into neither the wiki, where it would go stale the way a ticket's status does, nor *Decisions*. Open or close it there as `AGENTS.md` *Next steps* says, dated by the conclusion. A conclusion already applied changes nothing, which keeps a repeated run from reopening or duplicating a step: opening a step already under *Next* or *Done or dropped*, or closing one already under *Done or dropped*. Closing one with no matching item in either section adds it to *Done or dropped* with its opened date marked `> **Unresolved:**`. Then archive it as usual.

**A conclusion that settles a learning.** Before you finish, list every learned claim, settled or not, as `WIKI.md` *Finding things* says, and look for one this conclusion settles: the owner has now decided, taken a position or answered on that claim, for it or against it, whether for the first time or in place of what they settled before. Only a later conclusion settles it: a later `date:`, or the same day and filed after it. Change that claim's label where it stands, in whichever entry holds it, as `WIKI.md` *Learned claims* says, with the conclusion's `date:` as the day it was settled; the index line and frontmatter of that entry follow the rules above. Where it isn't clear that the conclusion settles it, its label stays as it is (one not settled stays unsettled), and your report says which one and why. A conclusion that only agrees with part of a claim is such a case.

## Learnings

A learning carries `source: learning`. One with no `from:`, or with neither `said:` nor `captured:`, can't be labelled: turn it away, changing nothing, and report it.

- **The wiki entry it bears on:** add it as a learned claim, in the form and by the rules `WIKI.md` *Learned claims* gives. Who and in what come from `from:`. Link to `cites:` where there is one, a path in the rethread folder as a relative link; where that path doesn't exist, leave the link off and say so in your report. Keep the body's wording, on one line.
- **Nothing else in the entry changes because of it** beyond its frontmatter, its index line and its `## Source` line. Don't label, soften or correct a claim that was already there.
- **It never goes under a project's *Decisions*,** nor anywhere in a project's `content/`.
- **It is filed not settled,** even where an earlier conclusion already speaks to it.
- **The same learning twice:** before you write, list every learned claim, settled or not, as `WIKI.md` *Finding things* says, and look for this claim from this source, however it is worded. Where it is there and the entry's `## Source` names another archived `learning-*.md` that holds it, this file is a duplicate: add nothing, leave its label as it is, and archive the file. Your report says it was already there, when it was settled if it was, and anything this file has that the claim lacks, such as a known date. Where `## Source` names no other such file, an earlier run of this one stopped partway: finish it, as *Running it again* says.

## Sources

If the file you are handed is a source, it is not translate's: it is distilled (`prompts/distill.md`). Change nothing, and report that it waits to be distilled.

## Archiving

`bash scripts/archive-file raw/<file>` moves a file to `/archive`, names it, and prints the new path. Use it for the move; never name an archived file by hand. To know the name before moving (to write the Source line first), `bash scripts/archive-file --name-only raw/<file>` prints exactly the path the move will use and touches nothing.

Archive the file only **after** its wiki entry (and any project README line) is written, with the Source path from `bash scripts/archive-file --name-only`. Archiving first means a failed write leaves a file in the permanent archive that no entry covers.

The preview doesn't reserve the name: if another file takes it before the move, the move gets another. So compare the path the move prints with the one you previewed, and where they differ, fix the entry's `## Source` line before you finish.

A move is the one irreversible step here, so `scripts/archive-file` does it and verifies it: it never overwrites, and it checks the archived bytes match the original. If it exits non-zero, leave things as they are — don't retry by hand — and report the error it printed.

## Depth

Say what happened and why it matters; don't pad an entry to make it look substantial, and don't compress past the point where the entry stops standing on its own.

## Finish

Before you finish, run `python3 scripts/check-wiki`: it holds every entry and the index to `WIKI.md`. Fix anything it reports in what this run wrote.

Everything translate writes (`/raw`, `/wiki`, `/archive`, project `content/`) is content, which stays in the rethread folder. Then report, for the one file: which it was; for a write that stopped before writing, which entry changed since it was shown; the entry it went into, created or merged into; for a learning, that it was filed as learned, or was already there; for a conclusion, any learning it settled; for a conclusion that is a decision, the project decision it added or merged into; where it moved in the archive, with the old and new name if it was renamed; anything left out, or any line of `OWNER.md` not followed, as *What a run needs* says; and anything you flagged as unresolved.
