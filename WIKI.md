# What a wiki entry is

This file is the definition of a wiki entry (`GLOSSARY.md` *Entry*) and of `wiki/INDEX.md`: what a finished entry looks like, however it was made. Every role reads it here. A session writes entries to it at close (`AGENTS.md` *Writing entries*), `python3 scripts/check-wiki` checks them against it, `scripts/frontmatter.py` reads the block it defines, and anyone searching the wiki finds things by it. When an entry is written, and on whose yes, is `AGENTS.md`'s business, not this file's.

The wiki is background for the curator, and every claim is dated (`README.md` says why).

## An entry

- One topic per entry, in `wiki/<topic>.md`, with a kebab-case filename.
- It opens with its frontmatter block (*Frontmatter* below), then its `#` title.
- Every claim carries a tag saying where it came from and when (*Tagging claims* below). Entries from before 2026-12-12 date and source their claims the older way (*Older entries* below).
- Related entries are linked with relative markdown links.
- Anything uncertain is marked inside the entry as `> **Unresolved:** ...` rather than guessed.
- No credential, key or token ever appears in an entry. Where a source held one, the entry says `[redacted credential]`.

## Tagging claims

A claim is each paragraph, and each list item. Every claim a session writes ends with exactly one tag, in one of two forms, so a session reading it, or quoting it on its own, can tell which it is:

- `*(decided YYYY-MM-DD)*`: the owner settled it that day, as a decision, a position or an answer.
- `*(per <who, in what>, said YYYY-MM-DD)*`: someone else's claim, dated when the source said it. Where that isn't known, `captured YYYY-MM-DD` takes the place of `said YYYY-MM-DD`: the day the source was saved. `<who, in what>` links the kept source where there is one: its file in `raw/` (`../raw/<file>`), an older one's in `archive/` or `sources/`, or its URL. It may hold commas, so the tag's date is always its last `, said` or `, captured`.

- **A claim that mixes the two** is written as two claims, each with its tag.
- **The owner settling a source's claim** adds a `decided` claim beside it, saying what they settled, which may be that they disagree. The `per` claim stays as it is: it is still what the source said.
- **Giving one back:** a `decided` claim is the owner's own position, and never goes stale for its age; only a later `decided` claim replaces it. A `per` claim is never their position or their decision: whoever repeats it says whose claim it is and when it was said, and it ages from that date.
- **The date** is the day the owner settled it, or the day the source said it: never the day it was written into the wiki, unless that is the day they settled it. A version number alone (`2.1.236`) is not a date.
- A claim whose date or source can't be recovered is marked `> **Unresolved:**` rather than given a guessed one.
- A `per` claim is never an atom, and never a `decision:` atom.

**A decision** is a choice the owner made between options, with the reason for it. Only a decision goes under a project README's *Decisions* or into a `decision:` atom. A position or an answer is a `decided` claim in the entry it bears on, as a decision is too, and is never called a decision.

## Writing an entry

`AGENTS.md` *Writing entries* says when an entry is written and on whose yes. Whatever writes one:

- **Merge into an entry, never overwrite it blindly.** Read it first, and change only what the owner was shown.
- **Refresh its frontmatter in the same write:** add questions and atoms for what was added, rewrite the summary if what the entry says changed, and bring `date` up to date (*Frontmatter* below). A `decision:` atom is only for a `decided` claim that is a decision (*Tagging claims* above).
- **Add or refresh its index line** in the same write (*The index* below): rewrite the clause if what the entry says changed, and set `updated` to today.
- **The same claim from the same source is in the wiki once,** however it is worded.
- **Write as the owner wants:** read `OWNER.md` first, and write in its voice preference, leaving out what it says to keep out of the wiki. With no such file, or nothing filled in, write all the same. `OWNER.md` never overrides a rule (`AGENTS.md` *Hard Rules* 7). Tell the owner what you left out, and any line of `OWNER.md` you didn't follow.
- **A ticket in another repo** is recorded as `AGENTS.md` *Tickets in other repos* says: never its status.
- **Say what happened and why it matters:** don't pad an entry to make it look substantial, and don't compress past the point where it stops standing on its own.

## Older entries

Entries written before 2026-12-12 date and source their claims in older ways. They stay as they are, still valid and still read, and no new claim is written in them.

- **An *As of* line:** a section drawn from one dated source opens with `*As of YYYY-MM-DD (source).*`, and an entry drawn from a single source may say it once under its title: `*All claims as of YYYY-MM-DD (source), unless dated otherwise.*` It dates the claims under it, and names where they came from. A claim dated otherwise carries its own inline date. An *As of* line never moves forward when a newer claim joins the section.
- **`## Source`,** at the end, names the archived file the entry was drawn from, by its path in `archive/`.
- **A learned claim** is someone else's claim the owner kept without settling it, one line of its own, read as a `per` claim:

```
> **Learned, not settled:** <the claim> — <who said it, and in what, linked when it has a link>, said YYYY-MM-DD.
```

  Its only ` — ` separates the claim from its source, and `captured YYYY-MM-DD` may stand for `said YYYY-MM-DD`. Once the owner settled it, the label reads as below, which is a `per` claim and a `decided` claim on the day it names, with `Owner:` saying what they settled:

```
> **Learned, settled YYYY-MM-DD:** <the claim> — <who, in what>, said YYYY-MM-DD. Owner: <what they settled, in a few words>.
```

- An archived `learning-*.md` is a learned claim without its label, and an archived `note-*.md` is something the owner settled on its `date:`.
- Where an older entry was drawn from a source, its *As of* line or its `## Source` says so: give those claims as the source's, not the owner's.

A new claim added to an older entry carries its tag as above. A section with no *As of* line and no tags carries an inline date in each list item, or an Unresolved mark.

## Frontmatter

The body is for reading; the frontmatter is for finding. A search hits the summary and the questions first, and the atoms are the exact things worth grepping for, so they must be right even when the body is long.

```
---
date: 2026-11-04
summary: One or two plain sentences saying what the entry concludes, not what it covers.
questions:
  - How should wiki entries be structured so they're easy to find?
  - What should go in a wiki entry's frontmatter?
  - Why not use embeddings for the rethread folder's search?
atoms:
  - decision: Explicit supersedes links instead of recency decay, because newer isn't always more correct (2026-11-04)
  - command: grep -rn "decision:" wiki/ lists every recorded decision (2026-11-04)
supersedes:
  - older-entry.md
---
```

- **`date`** — the most recent date any claim in the entry carries (its tag's date, or for an older entry, as *Older entries* says), so a reader can tell at a glance how fresh the entry is. Not the day it was written, and it moves forward only when a newer dated claim joins the entry.
- **`summary`** — one or two sentences, in the owner's voice, saying what the entry *says*. It is the card line on the published site.
- **`questions`** — 3 to 5 questions someone would actually ask that this entry answers, in the words they'd use rather than the entry's own. This is what covers synonyms: keyword search misses "pricing" when the entry says "cost", so the other word goes in a question.
- **`atoms`** — the exact, reusable things in the entry, each as `kind: text (YYYY-MM-DD)`, where kind is one of:
  - `error` — an exact error message, quoted as it appeared
  - `fix` — what resolved a problem
  - `command` — a working command or setting, copied exactly
  - `decision` — a decision as *Tagging claims* above defines it, with the reason in the same line

  Every atom carries the date it was true, like every other claim. An atom is only worth recording if someone would search for that exact string or need that exact reason later; a general claim belongs in the body, not here. An entry with nothing that qualifies has `atoms: []`.
- **`supersedes` / `superseded_by`** — only when one entry replaces another, the other entry's filename. Both sides are always set: the newer entry `supersedes` the older, and the older has `superseded_by` pointing back, plus a line under its title saying what replaced it and when. The older entry's claims stay as they are. This is how the wiki marks stale material, instead of trusting whichever entry is newer: a newer entry isn't always more correct, and a settled decision shouldn't fade just because it's old. Both keys are absent when nothing is replaced.

The block's format is fixed, because `scripts/frontmatter.py` reads it and is deliberately not a full YAML parser: one `key: value` per line with the value as plain text to the end of the line; lists as `key:` then `  - item` lines; `[]` for an empty list; no blank lines, no nesting, no multi-line values.

## The index

`wiki/INDEX.md` has exactly one line per entry, sorted by filename, and every line links to an entry that exists:

```
- [Title](entry-file.md) — what it says, in one clause · updated YYYY-MM-DD
```

The clause says what the entry says now, and `updated` is the day the entry last changed.

## Finding things

Search the frontmatter first — each entry's `summary`, `questions` and `atoms` — then open the entry, and follow a `per` tag's link (or an older entry's `## Source` line) to the source when the exact wording matters. If an entry has `superseded_by`, read the newer entry too and answer from it.

```sh
grep -rn "decision:" wiki/       # every recorded decision, with its reason and date
grep -rln "superseded_by" wiki/  # entries something newer has replaced
grep -rn "Unresolved:" wiki/     # everything flagged as uncertain
grep -rn "\*(decided " wiki/     # everything the owner settled, with the day
grep -rn "\*(per " wiki/         # everything a source said, with who and when
grep -rn "^> \*\*Learned, not settled:" wiki/  # in older entries: everything learned and not settled, with its source and date
grep -rn "^> \*\*Learned, " wiki/  # in older entries: the same, with what the owner has since settled
```
