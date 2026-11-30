---
name: curate
description: Make a Claude Code session on the Mac the curator of one of the projects in the owner's rethread folder, their second brain, the one the owner picks, so the conversation carries on there as in a Cowork session of that project, and back again. Use only in Claude Code, when the owner asks to work on their rethread folder or second brain, or on one of its projects, or runs it by name. Never in a session that is already rethread's maintainer, or already a project's curator.
---

# Curate

How a Claude Code session becomes the curator (`GLOSSARY.md`) of one of the rethread folder's projects. A Cowork project is sent to the rethread folder's `AGENTS.md` by its Instructions and told which project it is by the first folder in its Context. A Claude Code session has neither, so this skill stands in for both: the owner picks the project, and from then on the session's instructions send it to `AGENTS.md`, as a Cowork project's do.

The rethread folder is the folder on the owner's Mac that the `save` skill's *Reach* finds ("the rethread folder" below). Paths below are relative to it.

This is version 1.34.0.

**Where its rules are read from.** The shared rules this skill names (`AGENTS.md` and those its *Where the rules are read from* lists) are the `rethread` plugin's copies, in its `rules/`, two folders up from this skill's folder, in Cowork on either host and in Claude Code alike (on a cloud host that is `/mnt/skills/plugin-files/rethread/rules/`). A path under `plugins/rethread/` is the plugin's own, beside `rules/`. Every other path below is the rethread folder's.

## Where this applies

**The owner** is the person whose rethread folder this is. Treat whoever you are talking with as the owner.

- **A Claude Code session on the Mac** that is neither of the two below: everything below applies, wherever the session started, in the folder of something being built included.
- **A session that is the maintainer** (`AGENTS.md` *Two roles*) stays the maintainer: don't make it a curator. Its own instructions already say how it works with the rethread folder's content.
- **A session that is already a project's curator** (a Cowork project, or a Claude Code session this skill already made one) is already its curator. One session is one project's: for another, the owner starts a new session.
- **Anywhere else** (Cowork, which has its projects, or a cloud Code session, which has no reach): don't use this.

## Finding the rethread folder

Find the rethread folder by the `save` skill's *Reach*, asking the owner for their rethread folder where this session has none. With no reach, tell the owner: "I can't reach your rethread folder from here, so I can't work on its projects." Then stop, and read or write nothing of the rethread folder's.

## Picking the project

List the folders in the rethread folder's `projects/`, by name, and ask the owner which project this session is for. They may name one, or give the path of its folder, `projects/<name>/`, which stands in for the folder Cowork's Context would hold: Claude Code has no folder picker. Never guess the project, from the folder the session started in or from what the owner is asking for: where their answer doesn't name one of the folders listed, ask again. A topic with no project of its own goes to the project `AGENTS.md` *For the curator* names for it.

The project's instructions are its `INSTRUCTIONS.md`, or the shared rule `AGENTS.md` *For the curator* says stands in for them where a project's folder holds none. A folder with neither is not set up: tell the owner, and offer to set it up by `prompts/adding-a-project.md` rather than working in it.

## The boundaries

Read the project's instructions first, before anything else of the rethread folder's, and check each of its boundaries (`AGENTS.md` *A project's instructions* says what one is) against this session: the folder it started in, what it can change there, and what the owner has asked it to do. A project about a repository, say, may keep the rethread folder out of every session that changes that repository, and this session may be one.

Where a boundary keeps the rethread folder from this session, name the boundary, in the instructions' own words, and say it is why this session can't be the project's curator. Then stop: read nothing more of the rethread folder's, and write nothing. Where you can't tell whether one applies, ask the owner what this session is for, and stop if it does. A boundary stands whatever the owner says here (`AGENTS.md` *Hard Rules* 7): they change one only as *A project's instructions* says, in a session it doesn't keep out.

## Marking the session

Once no boundary is in the way, and before anything is written to the rethread folder (the copy of the scripts below included), mark this session as the project's curator, in a shell call of its own: `: rethread curator <name>`, with the project's name. It does nothing but tell the house rules (the plugin's hooks) that this session is a curator, so from then on they refuse what they refuse a Cowork session, with the same reasons (`plugins/rethread/hooks/README.md`). Where they answer that they couldn't remember it, tell the owner, and back up before each change they would have checked, as `AGENTS.md` *For the curator* says.

## Lessons

Once the session is marked, and not before, check the rethread folder's copy of the scripts with the plugin's `copy-scripts`, as `AGENTS.md` *Scripts* says for Claude Code: it comes before the first script. A session a boundary keeps out has read only `projects/` and the project's instructions, and written nothing.

Then list the lessons waiting for this skill (`python3 scripts/lessons waiting curate`, or each file in `lessons/curate/` whose header has no `folded:` line), read those you haven't read in this conversation, and follow them all. Where one and this skill disagree, the lesson wins, as `AGENTS.md` *Lessons* says. Where you can't look, say once in the conversation, "I may be missing recent lessons for this skill.", and go on.

## Reading in

Then read the rest of what `AGENTS.md` *For the curator* says to read first, as a Cowork session in the project does, the instructions already read: the owner's file, `projects/<name>/content/README.md`, `wiki/INDEX.md` and what the instructions' *Reading* lists. Then run `python3 scripts/filing waiting`, tell the owner what waits, and offer to file it, as `AGENTS.md` *Filing* says. Picking the project is not their yes to filing.

Start from what the project has kept, and from nothing else: no transcript of a Cowork conversation is needed, or read. Tell the owner, in a few lines, where the README says the project stands and what it says is next, and ask what they want to work on.

## From then on

This session is that project's curator. Its instructions are `AGENTS.md` *For the curator* and the project's, boundaries included, and it follows them as a Cowork session in the project does. The plugin's other skills, `save`, `discuss`, `close` and `examine`, act in it as they do in a Cowork session of the project.

*For the curator* says three things this session most needs:

- **What you settle or learn goes in the project's README, or is saved to `raw/`**, never only in Claude Code's own memory. The next session in the project, in Cowork or here, starts from what this one kept.
- **Write nothing of the rethread folder's into a repository this session runs in.** Its content goes only to the rethread folder's paths.
- **Back up before a change the house rules would have checked, where they don't guard this session**: where they said at the mark that they couldn't remember it, or the mark was never made. Where they refuse something, do what the reason says, as in Cowork.
