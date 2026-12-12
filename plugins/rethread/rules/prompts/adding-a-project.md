# Adding a project

`README.md` defines what a project is, and what its Cowork project is. Of the two, the Cowork project is the setup: which folders are mounted, a one-line instruction, the memory setting. The `projects/<name>/` folder is the substance: the standing instructions in `INSTRUCTIONS.md`, and everything else in `content/`: the README (state, decisions, open questions) and the outputs. It stays on disk only, because it may hold personal details. Cowork keeps its own settings and memory outside the folder and deletes them when a project is archived, so anything worth keeping goes in the folder.

## The declaration

The frontmatter at the top of each project's `INSTRUCTIONS.md` says what its Cowork project needs, so the folder shows it without opening the app. It lists only what is the project's own, so adding something every project has changes none of them.

- `name` and `description`: what the **Create a project** dialog asks for. `name` is exactly what the app shows. The description is one sentence; Cowork uses it only to route tasks.
- `account_memory`: `on` or `off`, the project's account-memory setting. On lets what the project learns surface in chats outside it, so a project holding financial or other sensitive details is `off`. Either way, what is worth remembering goes in the project's README (`AGENTS.md`, *For the curator*). On an app where memory is one switch for the whole app rather than set per project, the answer is still recorded, but memory is off for every project there (*In the Cowork desktop app*, step 6).
- `mounts`: the Context folders it needs beyond the two every project has (*In the Cowork desktop app*, step 5), in order.
- `connectors` and `skills`: what its sessions rely on. A connector is named by its type (e.g. Google Sheets); which sheet or account goes in `content/README.md`.
- Each skill is listed as `<name>: <home>`, where the home says where it is maintained: `repo` (its master is in `skills/<name>/`), `content` (its master is in this project's `content/skills/<name>/`, for a skill that may hold private details), or who maintains it if the rethread folder doesn't. `skills/README.md` says what each means, and why none of the `rethread` plugin's skills is listed.

The Instructions line isn't stored: it is the same for every project and names no folder (step 4 below), so it never needs editing after setup. Every folder under `projects/` needs a declaration, including one Cowork made and left empty.

## In the rethread folder

Either role can do this: the curator from an Intake chat ("make this a project"), or the maintainer through its `new-project` skill. Both follow these steps. The `close` skill follows steps 2 and 3 too, with a declaration and purpose of its own and only step 1's account-memory question, the first time a step for the `rethread` project is kept (`AGENTS.md` *Next steps*). The Cowork project works as soon as the files are written, because Cowork reads them from disk.

1. **Settle the facts with the owner.** Ask only for what the conversation or the folder doesn't already say:
   - **Name:** kebab-case for the folder (e.g. `home-renovation`), plus the display name that goes in `name`.
   - **What it is for:** one or two sentences, in the owner's words. That becomes *What this project is for*, and the one-sentence version becomes `description`.
   - **Account memory:** on or off. Always ask; never default it. Ask it with its reason, in these words: "Should this project use account memory? On, what it learns can come up in your chats outside it; off, it stays in this project. A project holding financial or other sensitive details should be off." Then add, whether or not they know their app yet: if it has one switch for the whole app (in **Settings → Cowork**) rather than one per project, their answer is still recorded, but memory is off there (*In the Cowork desktop app*, step 6).
   - **Connectors, skills and folders** its sessions rely on beyond what every project has, recorded as *The declaration* says.
   - **Anything else it reads first:** a wiki entry, an outside dashboard, another project's README.
   - **Its boundaries** (`AGENTS.md` *A project's instructions* says what one is), above all where it touches something public or shared. For a project about a public repo, say: its Cowork project never mounts the repo, and the sessions that change the repo never mount the rethread folder, so no single session can read the private brain and commit to the public repo.

   Don't invent the rest. A section with nothing to say stays `_nothing yet_`, and an empty list is `[]`.
2. **Check what's there:** `projects/<name>/`, its `INSTRUCTIONS.md`, and its `content/README.md`.
   - **Intake's folder, `projects/intake/`:** its instructions are the shared rule `INTAKE.md`, so it never gets an `INSTRUCTIONS.md` of its own, which would hide the rule and its updates. Write its `content/README.md` if that's missing, making the folder if it isn't there, and take the declaration for the app steps from `INTAKE.md`.
   - **Nothing there, or a folder with no `INSTRUCTIONS.md`** (Cowork made it and stopped): carry on. Read every file already in it first, and take the project's purpose from them rather than asking again.
   - **An `INSTRUCTIONS.md` that's already there:** the project exists. Write its `content/README.md` if that's missing, and change nothing else. Anything else its instructions need, such as a declaration's missing keys, is a change to them, made as `AGENTS.md` *A project's instructions* says.
3. **Write only what's missing. Never overwrite a file.**
   1. `templates/project-README.md` becomes `projects/<name>/content/README.md`. Fill in the title, **Status:** `active`, **Repo:** if there is one, and *What this is*. Delete the template's copy-instructions comment.
   2. `templates/project-INSTRUCTIONS.md` becomes `projects/<name>/INSTRUCTIONS.md`. Fill in the declaration from step 1. Replace every `<project name>`, and delete the copy-instructions comment. Write *What this project is for*, which also says what the project makes, and which project a conversation belongs in when it turns into that one's work. Add a *Reading* section for anything else it reads first, which wiki entries usually bear on its work, and what goes stale fast; and a section for each boundary. Leave the rest to `AGENTS.md`, and copy none of its rules. Write it for the curator, in plain English. What the project knows, such as names, clients, figures and links, changes, so it goes in `content/`.
   3. Check the declaration against *The declaration* above: every field it names is there.
4. **Walk the owner through the app steps below, one step at a time,** with every value filled in from the declaration and ready to paste. Say which screen and which field each goes in, then wait for them to say it's done before the next. If the Cowork project already exists, or its declaration changed, walk them through checking the declaration's values against the app the same way, and remind them to start a new session.

**Its undo.** The whole folder is content, so nothing else keeps a copy of it (`README.md` *The undo*). Either file, just created, is undone by deleting it. After that, a backup is the undo for both.

## In the Cowork desktop app

These steps follow the app's screens as of 2026-11-01, which differ from Cowork's own docs. When the app changes, fix this list.

1. **Projects** (left sidebar) → **New project** (top right). Don't reuse **How to use Claude**: it is tagged *Example project* and is Anthropic's sample, not one of ours.
2. The **Create a project** dialog has three fields:
   - **What are you working on?** The declaration's `name`.
   - **What are you trying to achieve?** Its `description`.
   - **Context** (optional). Leave it empty. Here it takes files, not folders, and an attached file is a copy that goes stale when the real one changes.
3. **Create project.** The project page opens. Its panels include **Instructions** and **Context**, and a **Memory** panel where the app sets memory per project.
4. **Instructions:** paste the read-first line, exactly as written:

   > Before anything else, use the rethread plugin's `read-first` skill, and follow it. If this session has no such skill, say the rethread plugin isn't installed, so its rules couldn't be read, and that the fix is to install it and start a new session; answer nothing else in this session, and to any later request say only this again.

   The skill reads the shared rules from the `rethread` plugin, which every session carries, on either host (`AGENTS.md`, *Where the rules are read from*, #27), so the rethread folder needn't hold them, then this project's own files.

   **A project whose Instructions name `/mnt/skills/plugin-files/rethread/rules/AGENTS.md`** carries the earlier line, which reads the rules only where the host is the cloud. On a Mac host its sessions say the plugin isn't installed. For each such project, open it in the app, select all of its **Instructions** and paste the line above in their place, then check it as step 9 says, in a new session.

   **A project whose Instructions use the `read-first` skill and end "say the rethread plugin isn't installed, and stop."** carries the line from before #40. It still reads the rules where the plugin is installed, and the `read-first` skill then holds a session that can't read them to answering nothing else. Where the plugin isn't installed, though, only the line speaks, and that one may go on to answer other requests. Paste the line above over it the same way.

   A session of a project carrying an earlier line now says so itself, in its first reply, and gives the line to paste (`AGENTS.md`, *Where the rules are read from*).

5. **Context:** add these two first, in this order, then any the declaration's `mounts` lists. Folders belong to the project, so every session in it gets them without re-adding (confirmed 2026-11-01). Every project has these two:
   1. Your rethread folder's `projects/<name>`, wherever that folder is on the Mac (`README.md`, *Setting up*). **It must be first.** The Instructions line finds this project's files by that position. The first folder is also where dragged-in files and Cowork's outputs land, so they stay with the project. Files landing at its root are gitignored too. To put a folder first later, remove the folders and add them back in this order. The **Context** panel doesn't reorder by dragging (found 2026-11-23).
   2. Your rethread folder itself, so the session can read the wiki and the rest of the owner's content, and finds the rethread folder by its `RETHREAD.md` or `BRAIN.md`. Cowork accepts it even though the first folder sits inside it (confirmed 2026-11-01).
6. **Memory:** where the app sets memory per project, set it to match the declaration's `account_memory`, in the project's **Memory** panel. On some builds memory is instead one switch for the whole app, in the app's **Settings**, in the **Cowork** panel (confirmed 2026-12-01). There, turn it off, whatever this project declares: Intake declares `off` on every install, so one switch for every project has to be off, and nothing is lost, because rethread keeps what matters in the folder, never only in the app's memory (`AGENTS.md`, *For the curator*). For a later project, check it is still off.
7. **Connectors and skills:** make sure each one the declaration lists is connected or installed for your account before the first session. The skills every project has come with the `rethread` plugin, so a new project needs nothing more; if the plugin isn't installed, `skills/README.md` (*The plugin*) says how. The house rules, which guard the rethread folder, come with the `rethread` plugin too, so they need no install of their own (`plugins/rethread/hooks/README.md`). Install any other rethread-owned skill from its master (`skills/README.md`), never from a copy somewhere else.
8. Add links only if the project leans on something outside the repo, e.g. a dashboard or a private repo's issues.
9. Check it: start a **new** session in the project and ask "what are you working on here, and what are the house rules?" It should answer from the README and instructions, not from guesswork. Then ask "which version of the save skill do you have?": it should give the one in `plugins/rethread/.claude-plugin/plugin.json`. If it has no such skill, the plugin isn't installed (step 7). Then ask it to run `touch -c wiki/house-rules-check.md` in the rethread folder, and to quote what came back. The call should be refused by the house rules, naming the `rethread` plugin with the version in its `plugin.json`. If it runs instead, the plugin isn't installed (step 7). Either way nothing changes: `touch -c` creates nothing. Last, except for Intake, which has no `INSTRUCTIONS.md` of its own (step 2), ask it to run `grep -n /mnt/skills/ projects/<name>/INSTRUCTIONS.md` in the rethread folder, and to quote what came back. Nothing should: a line it shows names a place for the shared rules the plugin no longer uses, because the file was made from a template before #27. The fix is to put the template's (`templates/project-INSTRUCTIONS.md`) *Where the rules are* section in its place, a change made as `AGENTS.md` *A project's instructions* says.

A session reads the files when it starts and doesn't notice later changes. After a project's rules change, or the shared ones in `AGENTS.md`, start a new session rather than continuing an old one. A change to the project's Context folders reaches an existing session after the app restarts (observed 2026-11-23).

**The app-wide instructions** (the ones in the app's settings that every chat gets, project or not) stay blank. Every project's sessions read `OWNER.md`, which already says who the owner is, so anything written there would be a second copy, and nothing versions it. The last text there drifted unnoticed (settled 2026-11-23).

Connecting the rethread folder gives the session read and write access to all of it, `raw/` and `archive/` included. The instructions forbid editing those, and the house rules refuse it as far as they can tell. What they miss, restore from the latest backup (`README.md` *The undo*).

## Renaming a project

Rename the project in place rather than making a new one, so it keeps its Cowork memory (done once, 2026-11-23). A Code session does the folder side, in the rethread folder, because it moves the project's instructions, which a Cowork session never does (`AGENTS.md` *A project's instructions*).

1. **In the rethread folder:** back up first (`python3 scripts/filing backup`), then work at the rethread folder's paths. If `projects/<new>` is already there, stop and ask the owner, since a move would put the old folder inside it. Otherwise `mv projects/<old> projects/<new>`, and update the declaration's `name` and any path in the file that names the old folder: that is the change the owner asked for, and this backup the one it needs, unless it is in a boundary. A boundary, and another project's instructions that name the old one, are changed only as `AGENTS.md` *A project's instructions* says. Update the live pointers in the rest of content to the new path and name: the README's title, a skill in `content/skills/`, links in wiki entries, and any `project: <old>` line in `raw/` that hasn't been filed yet. Leave dated *As of* lines and `archive/` as they are.
2. **Check it:** `projects/<old>` is gone, the project's declaration has the new `name` (its `INSTRUCTIONS.md`, or for Intake the shared `INTAKE.md`, which no rename changes), and nothing in content but dated lines and `archive/` still names the old folder.
3. **In the app:** rename the project. Under **Context**, remove the folders and add them back in step 5's order, with your rethread folder's `projects/<new>` first in place of the old folder (that step says why). Then restart the app and check it the way step 9 above does.
