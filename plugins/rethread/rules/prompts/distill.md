# Distill Prompt

A source is someone else's words that the owner saved for a reason (`GLOSSARY.md`). Distilling turns one into a distilled source in `sources/`, cut down around that reason, with every claim dated when the source said it. `SOURCES.md` defines it and its index line; read it before you write.

Their yes to a distilled source at the close of a conversation (the `close` skill), in Cowork or Claude Code, starts it, and nothing else does; a maintainer session's own way in is in `CLAUDE.md`, and takes the same steps. It works on one source at a time.

**A run writes exactly three things:** one distilled source in `sources/`, its line in `sources/INDEX.md`, and the original's move into `archive/`; besides those, only its own backup and lock (`scripts/filing`). Never write `wiki/` or any project's `content/`, and never edit a file in `raw/` or `archive/`. It is a rule you follow: the house rules refuse some of what breaks it in a curator's session, in Cowork or in Claude Code, and in the maintainer's nothing does.

**Work in the rethread folder.** Content lives only there, so read and write at its paths. Every path below is relative to it. If you can't run the scripts there (`AGENTS.md` *Scripts*), distill nothing and say so: the source stays waiting.

**Follow the lessons waiting for `distill`**, as `AGENTS.md` *Lessons* says, before you start.

**A dropped file travels with its companion**: the `file-*.md` file the `save` skill wrote beside it, naming it in `file:`. Wherever a step below reads, names or archives the source, do it for both; the distilled source's `archived:` is the file's path, not the companion's.

**A source and what completes it travel together too.** `completes:` in a source's header names the saved file whose content it supplies (the `save` skill). Handed either, look for the other as `SOURCES.md` *Finding a saved source* says, read the content from the one that has it, and name, distill and archive the two as one source; `archived:` is the path of the one with the content. A saved file already in `archive/` stays there, and only what completes it is archived.

**It says what the source claims, not what was said about it.** Nothing the owner or you said in discussing it goes in: what they made of it is a conclusion or a learning. Their reason is the `why`, and nothing more.

## Steps

1. **Read the source** by its `source:` key (the `save` skill, `plugins/rethread/skills/save/SKILL.md`, has each kind's header). When it was said is its `said:` line, or `published:` in an older `yt-` capture.
   - `youtube-paste`: keep a timestamp only where it points at something worth re-watching.
   - `email`: drop signatures, footers and quoted history that add nothing.
   - `web-page`: where its `content:` is `fetched` or `pasted`, read what is there, and never fetch it again. What it holds under its last `## From the owner` is the owner's own remark, not one of the page's claims: use it with the `why`.
   - `meeting-summary`: the summary as pasted.
   - `file`: the file the companion names. A `.zip`: list what's inside and read what bears on the why. A file you can't read: say so and stop. If the file says when it was written, that is when it was said.
   - **No content kept** (`content: none`, or a link with no `content:` line) and nothing completing it: if it is a web page, fetch the URL now, with the owner here, and keep the day you fetched it and the page's own date if it shows one. If that doesn't get the page's content (the `save` skill says what does), or it is any other kind, say so and stop: archive nothing. The owner can supply the content as the `save` skill says and have it distilled then.
   - **No capture header** (a file that predates capture, or one dropped without a companion): ask the owner once why they saved it and when it was said, unless they have told you. What they don't know stays a visible gap.
2. **Name it:** preview the original's archive name with `bash scripts/archive-file --name-only raw/<file>` and name the distilled source from it as `SOURCES.md` says. If one by that name already exists in `sources/`, its header says which: where its `archived:` is the path just previewed and its title is this source's, an earlier run stopped partway, so take the lock as below, finish what is missing, and go on from step 5. Otherwise stop and say so: archive nothing.
3. **Take the lock and back up,** once nothing is left to ask the owner: `python3 scripts/filing lock "<who you are>"`, as `AGENTS.md` *Filing* says, then `python3 scripts/filing backup`. Content isn't in git, so that snapshot is the run's only undo. If the lock is refused, stop, and don't unlock: it is someone else's. Once you hold it, release it last, however the run ends, a failed backup included: `python3 scripts/filing unlock "<who you are>"`. If the backup fails, stop before writing anything. Stopped either way, report it: the source stays waiting.
4. **Write it** as `SOURCES.md` defines it, if `sources/` still has none by that name; if one has appeared, stop and say so. Cut down around the `why`: say what the source claims that bears on it, and leave the rest. A 25-minute transcript is usually 15 lines.
5. **List it** in `sources/INDEX.md`, creating the file if it's missing.
6. **Archive the original** with `bash scripts/archive-file raw/<file>`, only after the distilled source and its index line are written. Compare each printed path with the preview; where they differ, fix `archived:`. If it exits non-zero, leave things as they are and report its error.
7. **Check:** run `python3 scripts/check-sources` and fix what it reports in the distilled source or the index.
8. **Release the lock.**

## Report

The distilled source's path and its index line, what was archived and under which name, and every Unresolved mark you wrote.
