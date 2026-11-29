---
name: distill
description: Distill one source waiting in raw/ (any kind the save skill names) into a dated distilled source in sources/, cut down around the owner's reason for saving it, then archive the original. Use when the owner runs /distill with a raw file, or asks which sources are waiting to be distilled.
---

# Distill a source

How the owner distills a source from a Claude Code session. `prompts/distill.md` is the method, and all of it.

**Work in the rethread folder.** Content lives only there, never in the repository, so read and write at the paths of the rethread folder `bin/brain where` names, from the main checkout and a worktree alike. Where it names none, say what it says and distill nothing.

**Where its rules are read from.** This Claude Code skill runs only in rethread's own repository, so the shared rules it names are the repository's masters, a worktree's in a worktree (`AGENTS.md` *Where the rules are read from*). Content is the rethread folder's.

## The argument

- **A file in `raw/`** (`/distill raw/email-renewal-terms-2026-11-02.md`): follow `prompts/distill.md` on that one source.
- **Nothing:** list the sources waiting in `raw/` (every file not named `note-*.md` or `learning-*.md`), one line each with its kind and `why`, pairing a dropped file with its companion, and a source with what completes it. Then stop.
- **A `raw/note-*.md` or `raw/learning-*.md` file:** it is a conclusion or a learning, not a source. Say that it is filed, not distilled (`AGENTS.md` *Filing*), and stop.

One source per run. A second one is a second `/distill`.
