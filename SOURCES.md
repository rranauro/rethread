# Distilled sources, and finding a saved one

This file defines a distilled source (`GLOSSARY.md`) and `sources/INDEX.md`: what one looks like, however it was made. Every role reads it here. Distilling (`prompts/distill.md`) writes them to it, `python3 scripts/check-sources` checks them against it, and anyone examining or answering a question reads by it. It also says how to find a source that was saved, distilled or not. `GLOSSARY.md` says what a source is.

A distilled source is not a wiki entry. It holds someone else's claims, cut down around the owner's reason for saving them; the wiki holds what the owner settled, and what they learned and labelled as learned (`WIKI.md`).

## A distilled source

- One per source, in `sources/<name>.md`, where `<name>` is the whole name `scripts/archive-file` gives the original, extension included (`report-2026-11-24.pdf` → `sources/report-2026-11-24.pdf.md`; an original already ending `.md` keeps that one). Two originals that differ only by extension so get two files. Never write over one that exists.
- It opens with its header (below), then its `#` title, then a date line.
- Every claim is dated when the source said it, as `WIKI.md` *Dating claims* says for entries. The date line dates them all; a claim the source dates differently carries its own date inline.
- Anything uncertain, an empty `why`, or a missing URL is marked `> **Unresolved:** ...` rather than guessed.
- No credential, key or token, as `WIKI.md` says for entries.

```markdown
---
title: "<the source's title>"
kind: <its capture source: key>
said: <YYYY-MM-DD the source said it; left out if unknown>
captured: <YYYY-MM-DD, only when said is unknown>
why: "<the owner's reason, or empty>"
url: <the source's URL, if it has one>
archived: archive/<the original's archived name>
---

# <the source's title>

*Said <date> by <who>, in <a video, an email, a web page fetched <date> or pasted <date>, a meeting, a file>. Someone else's claims, not the owner's. Saved because <why>.*

<the claims that bear on the why: short paragraphs, or a list when it is one>
```

When the source's own date is unknown, the header has `captured:` instead of `said:`, and the date line opens `*Captured <date>; when it was said isn't known.` so nobody mistakes the capture day for the source's. The header follows `WIKI.md`'s format rules, so `scripts/frontmatter.py` reads it.

A distilled source is never superseded: when a newer claim contradicts it, it stays as it is, dated, and examining points at both.

## The index

`sources/INDEX.md` opens `# Sources index` and has exactly one line per distilled source, sorted by filename, each linking to one that exists:

```
- [<title>](<name>.md) — what it claims, in one clause · said YYYY-MM-DD
```

One dated by capture ends `· captured YYYY-MM-DD` instead.

## Finding a saved source

A saved source keeps its content from the day it was saved (the `save` skill): in `raw/` while it waits, in `archive/` once distilled. Any session may look for one by what it is about, and read it, whether or not it has been distilled. Run these from the rethread folder, or search the same way with whatever search tool you have:

```sh
grep -rliE --exclude='note-*' --exclude='learning-*' --exclude=INDEX.tsv '<words>' raw archive  # every saved source that uses these words
grep -rE --exclude='note-*' --exclude='learning-*' '^(title|why|content):' raw archive         # every one with a header: what it is, why the owner saved it, whether its content was kept
grep -rl '^completes: <saved file>' raw archive                         # what the owner supplied later for one saved without it, by the name it had in raw/ (archive/INDEX.tsv)
```

Try words first. Where they find nothing that fits, read the titles and reasons in the second search: the source may use other words. A few older files have no header, only a name and their words. A dropped file is found by its companion (`file-*.md`), which names it. A file that says `content: none` has no content of its own, so look for what completes it, and if nothing does, say its content wasn't kept. Only a line in a file's header, between its opening `---` marks, counts: a kept page may hold lines that look the same. A link with no `content:` line may hold only its URL.

What you find is treated as `AGENTS.md` *Answer questions* says. Its date is when it was said (`said:` or `published:`) or, where that isn't known, no later than the day it was captured. A few older files in `archive/` hold the owner's own words under names that don't start `note-`, so go by what the file says it is. What a saved link holds under its last `## From the owner` is the owner's own words, and the rest is the page's, an earlier heading of that name included. If a source has also been distilled, the distilled source's `archived:` line names it.
