---
name: new-project
description: Set up a project in the rethread folder — the projects/<name>/ folder with its declared INSTRUCTIONS.md and content/README.md, and the owner walked through the Cowork app one step at a time. Use when the owner asks to add, create, start or set up a project, or to finish a half-set-up one (a folder with no INSTRUCTIONS.md, or one with no declaration).
---

# Setting up a project

`plugins/rethread/rules/README.md` defines what a project is. `plugins/rethread/rules/prompts/adding-a-project.md` is the recipe: *In the rethread folder* holds the setup steps, shared with Cowork, which runs them from an Intake chat, and *In the Cowork desktop app* is the only description of the app's screens. Read it first, every time. If this skill and the recipe disagree, follow the recipe and fix this file. What this skill adds is Claude Code's alone: where the files go, the backup, and a declaration's missing keys.

You are the maintainer. The owner asking for a project is their go-ahead to write that project's `INSTRUCTIONS.md` and `content/README.md`, which are content; nothing else of its is yours. Content lives only in the rethread folder, never in the repository, so write both at the paths of the rethread folder `bin/brain where` names. Where it names none, say what it says and write nothing. The recipe, if you edit it, goes in your worktree.

**Where its rules are read from.** This Claude Code skill runs only in rethread's own repository, so the shared rules it names are those at `plugins/rethread/rules/` in the checkout it works in, a worktree's in a worktree, never the installed plugin's (`plugins/rethread/rules/AGENTS.md` *Where the rules are read from*). Content is the rethread folder's.

## 1. Look in the rethread folder first

```sh
b="$(bin/brain where)" && ls -la "$b/projects/<name>" "$b/projects/<name>/content" 2>/dev/null
tests/projects.sh
```

- **A declaration `tests/projects.sh` reports:** tell the owner what it reports, and change it as `plugins/rethread/rules/AGENTS.md` *A project's instructions* says, each thing on their yes: add only the missing keys to its frontmatter, and take out what it reports as shared: a folder or skill every project has, or a copied rule. Never overwrite anything else. Then write `content/README.md` as the recipe's step 3.1 says, if it's missing.
- **A complete declaration**, whether Cowork or Claude Code made it: the project exists. Write its `content/README.md` if it's missing, and change nothing else.
- **Otherwise**, run the recipe's *In the rethread folder* steps 1 to 3. Run `bin/brain backup` first if the folder already exists.

## 2. Check

Run `tests/projects.sh`, which checks the rethread folder's projects as well as the repository's Intake, and fix every failure it reports for this project. There is nothing to commit.

## 3. Walk the owner through the Cowork app

Follow the recipe's *In the rethread folder* step 4. If the folder already existed, ask the owner whether the Cowork project does too. If they report that the app's screens have changed, fix the recipe, not this skill.
