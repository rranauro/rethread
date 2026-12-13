# Finding a saved source, and older distilled sources

This file says how to find a source that was saved, and how to read an older distilled source. Every role reads it here. `GLOSSARY.md` says what a source is. A source is kept as the owner gave it and stays where it was saved: what a conversation takes from it is kept as claims in a wiki entry, each tagged with the source and the date it said it (`WIKI.md` *Tagging claims*). No separate distilled file is made.

## Finding a saved source

A saved source keeps its content from the day it was saved (the `converse` skill), in `raw/`, where it stays; one moved before 2026-12-12 is in `archive/`. Any session may look for one by what it is about, and read it. Run these from the rethread folder, or search the same way with whatever search tool you have:

```sh
grep -rliE --exclude='note-*' --exclude='learning-*' --exclude=INDEX.tsv '<words>' raw archive  # every saved source that uses these words
grep -rE --exclude='note-*' --exclude='learning-*' '^(title|why|content):' raw archive         # every one with a header: what it is, why the owner saved it, whether its content was kept
grep -rl '^completes: <saved file>' raw archive                         # what the owner supplied later for one saved without it, by the name it had in raw/ (archive/INDEX.tsv)
```

Try words first. Where they find nothing that fits, read the titles and reasons in the second search: the source may use other words. A few older files have no header, only a name and their words. A dropped file is found by its companion (`file-*.md`), which names it. A file that says `content: none` has no content of its own, so look for what completes it, and if nothing does, say its content wasn't kept. Only a line in a file's header, between its opening `---` marks, counts: a kept page may hold lines that look the same. A link with no `content:` line may hold only its URL.

What you find is treated as `AGENTS.md` *Answer questions* says. Its date is when it was said (`said:` or `published:`) or, where that isn't known, no later than the day it was captured. Files named `note-*` or `learning-*` are older files of what the owner settled or kept, not sources (`README.md` *What raw holds*), and a few older files in `archive/` hold the owner's own words under other names, so go by what the file says it is. What a saved link holds under its last `## From the owner` is the owner's own words, and the rest is the page's, an earlier heading of that name included. If an older distilled source was made from it, that one's `archived:` line names it.

## Older distilled sources

`sources/` holds distilled sources, made before 2026-12-12: each is one source cut down around the owner's reason for saving it, never an entry, and listed in `sources/INDEX.md`. Nothing writes one now, and nothing changes one. Read one as someone else's claims, never the owner's, dated as it says: its date line and `said:` give when the source said them, or `captured:` where that wasn't known, and `why:` is the owner's reason for saving it. `archived:` names the original, in `archive/`. `python3 scripts/check-sources` still checks them, against the form they were written in.
