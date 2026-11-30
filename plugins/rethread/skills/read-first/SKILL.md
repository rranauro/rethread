---
name: read-first
description: Start a session of a Cowork project in the owner's rethread folder, their second brain, by reading the rethread plugin's shared rules, then the project's own instructions and README, before anything else. Use only in Cowork, at the start of a session, when the project's Instructions say to use it, on either host. Never in Claude Code, where the curate skill does this, or in a session that has already read them.
---

# Read first

How a session of a Cowork project starts, on either host. A project's Instructions line sends the session here before anything else (`prompts/adding-a-project.md`), because the rules every project shares are in the `rethread` plugin, and only a skill of the plugin can say where the plugin is on every host.

This is version 1.34.0.

**Where its rules are read from.** The shared rules this skill names (`AGENTS.md` and those its *Where the rules are read from* lists) are the `rethread` plugin's copies, in its `rules/`, two folders up from this skill's folder, in Cowork on either host and in Claude Code alike (on a cloud host that is `/mnt/skills/plugin-files/rethread/rules/`). A Cowork session's host is the cloud or the Mac (`GLOSSARY.md` *Host*), and the plugin's folder is somewhere else on each: the folder this skill was loaded from is the one place every host names. Every other path below is the project's own folder's, or the rethread folder's.

## Where this applies

**The owner** is the person whose rethread folder this is. Treat whoever you are talking with as the owner.

- **A Cowork session of a project,** on either host, whose Instructions send it here: everything below applies, at the start of the session.
- **Anywhere else** (a Claude Code session, which the `curate` skill makes a project's curator, or a session that has already read them): don't use this.

## Reading in

In this order, before anything else in the session:

1. **The shared rules.** Read `AGENTS.md` in the plugin's `rules/`, two folders up from this skill's folder. If it isn't there, tell the owner the `rethread` plugin's rules couldn't be read from where this skill was loaded, say which folder you looked in, and stop: guess at no rule, and don't look for another copy, which may not be the plugin's.
2. **The project's own.** Then `INSTRUCTIONS.md` and `content/README.md` in this project's own folder (the first one in Context). Where its folder holds no `INSTRUCTIONS.md`, `AGENTS.md` *For the curator* says what stands in for them.
3. **Follow them.** `AGENTS.md` says what else to read first, every session, and what the session may do. From here on, read every shared rule a rule or a skill names in the plugin's `rules/` too, never in the rethread folder.

## Lessons

Once the session reaches the rethread folder, list the lessons waiting for this skill (`python3 scripts/lessons waiting read-first`, or each file in `lessons/read-first/` whose header has no `folded:` line), read those you haven't read in this conversation, and follow them all. Where one and this skill disagree, the lesson wins, as `AGENTS.md` *Lessons* says. Where you can't look, say once in the conversation, "I may be missing recent lessons for this skill.", and go on.
