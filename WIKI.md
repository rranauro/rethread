# What a wiki entry is

This file is the definition of a wiki entry and of `wiki/INDEX.md`: what a finished entry looks like, however it was made. Every role reads it here. Translate writes entries to it, `python3 scripts/check-wiki` checks them against it, `scripts/frontmatter.py` reads the block it defines, and anyone searching the wiki finds things by it. How and when entries get written is translate's business (`prompts/translate.md`), not this file's.

The wiki is background for the curator, and every claim is dated (`README.md` says why).

## An entry

- One topic per entry, in `wiki/<topic>.md`, with a kebab-case filename.
- It opens with its frontmatter block (*Frontmatter* below), then its `#` title.
- Every claim carries a date (*Dating claims* below).
- Every claim the owner learned and has not settled is labelled (*Learned claims* below); a claim with no label is one they settled, though entries from before 2026-11-24 may rest on sources (`README.md` *What waits in raw*).
- Related entries are linked with relative markdown links.
- Anything uncertain is marked inside the entry as `> **Unresolved:** ...` rather than guessed.
- No credential, key or token ever appears in an entry. Where a source held one, the entry says `[redacted credential]`.
- It ends with `## Source`, naming the archived file it was drawn from by its path in `archive/`, exactly as `scripts/archive-file` printed it.

## Dating claims

- A claim's date is when its source said it (a learned claim's, as *Learned claims* below says) — the date in the archived filename, a `published:` line, or a date inside the raw file — not the day it was written into the wiki or captured. Where only a capture date exists, the claim uses it and says "captured".
- A section drawn from one dated source opens with `*As of YYYY-MM-DD (source).*`. An entry drawn from a single source may say it once under its title: `*All claims as of YYYY-MM-DD (source), unless dated otherwise.*`
- A claim whose date differs from its section's or entry's *As of* line carries its own inline date. An *As of* line keeps its source's date: it never moves forward when a newer claim joins the section, because that would silently re-date the older claims.
- A version number alone (`2.1.236`) is not a date; the claim also carries the date of the source that announced it.
- A claim whose date can't be recovered is marked `> **Unresolved:**` rather than given a guessed date.

So every section of prose (the intro and each `##` section, except *Source* and *Related*) carries a date or an Unresolved mark, and in a section with no *As of* line of its own, each list item carries its own.

## Learned claims

A learning (`GLOSSARY.md`) is someone else's claim that the owner kept without settling it. The label is on the claim itself, so one entry can hold both kinds and a claim quoted on its own still says which it is. Each is one line, with a blank line before and after it, in exactly this form:

```
> **Learned, not settled:** <the claim> — <who said it, and in what, linked when it has a link>, said YYYY-MM-DD.
```

- **Its date** is when the source said it, from the learning's `said:` line. Where that isn't known, `captured YYYY-MM-DD` takes the place of `said YYYY-MM-DD`, from its `captured:` line. The learning's own `date:` and the date in its filename are the day the owner kept it, and date nothing. A learned claim carries its own date whatever *As of* line is above it. It dates nothing around it, and it doesn't move the entry's frontmatter `date` unless the entry holds only learned claims.
- **The claim** has no period before the dash, and that ` — ` is the only one before the date, so the claim and its source can be told apart: where the claim or a title has one of its own, write a comma. Where it has a link, what it was said in is the link's text.
- **It goes beside the claims it bears on.** Its label is its only mark: there is no section for learnings.
- **When a later conclusion settles it,** the label changes in place, and the line ends with what the owner settled, which may be that they disagree. When a conclusion after that one replaces what they settled, the label takes the new date and words. The conclusion is also merged as any conclusion is, into the entry it bears on:

```
> **Learned, settled YYYY-MM-DD:** <the claim> — <who, in what>, said YYYY-MM-DD. Owner: <what they settled, in a few words>.
```

- **Giving one back:** while it is not settled it is never the owner's position or their decision. Whoever repeats it says that the owner learned it, who said it and when. Once it is settled, answer from what they settled, the latest if a conclusion has since replaced it. An archived `learning-*.md` is the same claim without its label, so it is given back by the label in its entry.
- It is never an atom, which can't carry the label, and never under a project's *Decisions*. The summary and the index clause needn't mention one; where they do, only as learned (`... Not settled: learned from <who> that ...`).
- A learning never replaces a claim the owner settled, nor another learning: both stay, each with its date.
- The same claim from the same source is in the wiki once, however it is worded.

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

- **`date`** — the most recent date any claim in the entry was true (see *Dating claims*), so a reader can tell at a glance how fresh the entry is. Not the day it was written, and it moves forward only when a newer dated claim joins the entry.
- **`summary`** — one or two sentences, in the owner's voice, saying what the entry *says*. It is the card line on the published site.
- **`questions`** — 3 to 5 questions someone would actually ask that this entry answers, in the words they'd use rather than the entry's own. This is what covers synonyms: keyword search misses "pricing" when the entry says "cost", so the other word goes in a question.
- **`atoms`** — the exact, reusable things in the entry, each as `kind: text (YYYY-MM-DD)`, where kind is one of:
  - `error` — an exact error message, quoted as it appeared
  - `fix` — what resolved a problem
  - `command` — a working command or setting, copied exactly
  - `decision` — a decision as `GLOSSARY.md` defines it, with the reason in the same line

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

Search the frontmatter first — each entry's `summary`, `questions` and `atoms` — then open the entry, and follow its `## Source` line to the archived raw file when the exact wording matters. If an entry has `superseded_by`, read the newer entry too and answer from it.

```sh
grep -rn "decision:" wiki/       # every recorded decision, with its reason and date
grep -rln "superseded_by" wiki/  # entries something newer has replaced
grep -rn "Unresolved:" wiki/     # everything flagged as uncertain
grep -rn "^> \*\*Learned, not settled:" wiki/  # everything learned and not settled, with its source and date
grep -rn "^> \*\*Learned, " wiki/  # the same, with what a conclusion has since settled
```
