# Rethread

The owner (`GLOSSARY.md`) saves sources into `/raw`, and talks things through with a session. What they settle, and what they take from a source, become claims in clean entries in `/wiki`, each tagged as decided by them or as said by a source, written at the end of the conversation on their yes. That's it.

**Wiki = background for the curator. Every claim is dated.**

The wiki's main reader is the curator, not the owner, who mostly talks to the curator with the wiki as background. The curator treats what it finds as true, so every claim carries the date it was true, and `wiki/INDEX.md` gives it a map for choosing which entries to open.

## Folders

A rethread folder is one folder on the Mac (*Setting up* below). It holds:

- `/raw` — the sources the owner saved, one raw file each, kept as they gave it (*What raw holds* below)
- `/wiki` — the owner's settled thinking, and what they have taken from sources without settling it, tagged as one or the other on each claim (`WIKI.md` *Tagging claims*). Clean entries written by AI at the end of a conversation, one topic per file
- `/sources` — older distilled sources, made before 2026-12-12 and listed in `sources/INDEX.md`. Someone else's claims, kept apart from the wiki; nothing writes one now. `SOURCES.md` says how to read one.
- `/wiki/INDEX.md` — the map of the wiki, one line per entry (`WIKI.md` *The index*)
- `/projects` — active work, one folder per project: `INSTRUCTIONS.md` (what is the project's own; `AGENTS.md` *For the curator* has the rest), `content/` (its README, decisions and outputs) and `next/` (its next steps, one file each; `AGENTS.md` *Next steps*). An install starts with Intake, whose folder is `projects/intake`, and its owner makes the rest. Intake's instructions are a shared rule, `INTAKE.md`, so its folder needs none of its own. A project is its `projects/<name>/` folder; the Cowork project is that folder registered in the app. The frontmatter at the top of each `INSTRUCTIONS.md` declares what its Cowork project needs (the recipe says what it holds). `prompts/adding-a-project.md` is the recipe: an Intake chat in Cowork can follow it to set a project up, and so can the maintainer.
- `/OWNER.md` — who the owner is, in their words (`AGENTS.md` *For the curator*). Each install has its own, made from `templates/OWNER.md`, and no update changes it.
- `/RETHREAD.md` — what marks this folder as a rethread folder, written by setup (*Setting up* below). Sessions take the rethread folder by it. A folder set up before the rename holds `BRAIN.md` instead, which marks it just the same; renaming it is never required.
- `/archive` — older `/raw` files, moved there before 2026-12-12 once they were handled. Nothing moves a file there now.
- `/scripts` — the scripts sessions run against content (`scripts/filing` and the rest): a copy of the `rethread` plugin's `scripts/`, stamped with its version, which a session makes and remakes itself (`AGENTS.md` *Scripts*)
- `/backups` — the snapshots sessions take before they change content (*The undo* below)

The rules (this file, `AGENTS.md`, `GLOSSARY.md`, `WIKI.md`, `SOURCES.md`, Intake's instructions `INTAKE.md`, `prompts/` and `templates/`) aren't in the folder: they come with the `rethread` plugin, with its skills, its scripts and its hooks, the house rules, which refuse what a Cowork session may not do to the rethread folder and say why (`AGENTS.md` *Where the rules are read from*).

## The Loop

1. The owner brings a source: drops, links or pastes it. It is read at once and saved into `/raw` right then, with its content and their reason where they gave one, without asking (the `converse` skill). It stays there as they gave it.
2. They talk it through, in any project, with what the wiki holds on the topic as background and outside facts looked up with their dates (the `converse` skill, which leads every conversation). Nothing in the conversation asks to keep anything.
3. At the end they can close the conversation (the `close` skill): one list of what it hasn't kept yet (the entries it would write, sources not yet saved, next steps, a change to a project's README), they strike what they don't want, and say yes once. Each entry on it is shown as its proposed change, with the earlier wording beside the new, and on their yes it is written right then, after a backup, with every claim tagged as decided or as said by a named source (`AGENTS.md` *Writing entries*). Nothing waits in between, and a no leaves the wiki as it was.
4. What the work taught about how rethread or one of its skills should work: the owner keeps it at close as a next step for the `rethread` project, and the maintainer takes it up in rethread's repository. A skill changes only when that change is released, never by anything kept in the rethread folder (`AGENTS.md` *Next steps*).
5. Read the updated `/wiki`.
6. When the owner asks what they have on a topic (over any period) or where a project stands, the `converse` skill looks back over it: what they settled, what they took from sources and what sources say, kept apart, with themes, open questions, what went quiet and what may be stale. It writes nothing; what they keep goes through close. A task an installed add-on covers is handed to that add-on's skill.

Entries are written in Cowork and in Claude Code alike: the write limit is a rule the session follows (`AGENTS.md` *Writing entries*). A conversation keeps one thing, the entry, since 2026-12-12 (#54): before that, conclusions and learnings waited in `/raw` to be filed, and sources were distilled into `/sources`.

Who does what: the curator works on the owner's content day to day, and the maintainer, with the user, changes how rethread runs (`GLOSSARY.md`). `AGENTS.md` has the table.

## What raw holds

`/raw` holds sources (`GLOSSARY.md` *Source*): each kept as the owner gave it, with the day it was saved as `captured:`, so any session can find and read it (`SOURCES.md` *Finding a saved source*). Saving a link fetches its page (decided 2026-11-24). Don't call one "raw", since `/raw` is only where it is kept.

- A source stays where it was saved. Nothing cuts it down, moves it or edits it: the conversation that reads it keeps what the owner takes from it as claims in an entry, each tagged with the source and the date it said it, linking the source.
- What the owner settles is never kept in `/raw`: it is a claim tagged as decided, in the entry it bears on.
- An older `/raw` may also hold a conclusion, `raw/note-*.md`, or a learning, `raw/learning-*.md`, saved before 2026-12-12. Read one as what the owner settled on its `date:`, or as someone else's claim it names, as `WIKI.md` *Older entries* says of the same in an entry. Nothing files it now: keeping it in the wiki is a conversation's, on the owner's yes, like any entry.

Entries written before 2026-11-24 may rest on sources directly, and those before 2026-12-12 date and source their claims the older way (`WIKI.md` *Older entries*). They stay where they are, unchanged.

## Prompts

Leading a conversation and closing it are skills, not prompts, since a session carries a skill with no reach, in Cowork in any project or Claude Code with the owner. A Claude Code session on the Mac becomes a project's curator by the `curate` skill, which asks the owner which project and reads it in as a Cowork session in that project starts, so a conversation can move between the two apps and carry on from what the project kept. `converse` leads every conversation, and turns a source the owner brings (transcript, email, web page, meeting summary, dropped file) into a new file in `/raw`; it and `close` are in *The Loop* above.

| Prompt | What it does |
| --- | --- |
| `prompts/adding-a-project.md` | Setting a project up, or renaming one, in the rethread folder and in the Cowork app; followed from an Intake chat or in a Code session |

## Conventions

- `GLOSSARY.md` defines rethread's words. Every role reads it there.
- `WIKI.md` defines a wiki entry and `wiki/INDEX.md`, and says how to search them. Every role reads it there.
- Archive filenames are slugs with the date last: `some-note-2026-10-08.md`. `scripts/archive-file` names them.
- Nothing is ever deleted from `/raw` or `/archive` — only moved.
- No credentials in the wiki. Ever. The curator repeats what it reads there, and backups copy it.

## The undo

Content lives only in the rethread folder, on the Mac, because it can hold personal details. Nothing else keeps a history of it, so a backup is its undo. Writing entries takes one before it writes (`AGENTS.md` *Writing entries*), and close before changing project READMEs; the curator takes one before changing `OWNER.md`, and any session before changing a project's instructions (`AGENTS.md` *A project's instructions*). Each is made with `python3 scripts/filing backup` and goes into the rethread folder's own `backups/`, because a Cowork session sees only the rethread folder; later snapshots leave that folder out, so they don't nest. To undo a write, restore from the snapshot taken just before it.

## Setting up

A rethread folder is one folder on the Mac named `rethread` or `rethread-<suffix>` (`rethread-studio`, say), or, set up before the rename, `second-brain` or `second-brain-<suffix>`, anywhere on the Mac, spaces in its path included. The owner chooses the name, and may rename it later within that pattern. That name is how the house rules, the `rethread` plugin's hooks, know the rethread folder, since they see a session's calls and not the Mac (`plugins/rethread/hooks/README.md`, *Where the rethread folder is*). A folder named otherwise isn't guarded. Any folder in that pattern is taken for a rethread folder, so one that already holds someone else's files is never set up as one. The rethread folder's projects are folders inside it, in `projects/`. Every Cowork project connects that folder, so the folder a project connects is what says where the rethread folder is.

1. Install the account's plugin, `rethread`, at claude.ai/plugins. Where Claude can't reach the plugin marketplace, as in some managed builds of the desktop app, install it from a release zip (`GLOSSARY.md`) by Upload plugin instead, as `skills/README.md` *The plugin* says. Its hooks are the house rules, which guard the rethread folder (`plugins/rethread/hooks/README.md`), so there is nothing else to install. An account that installed the old `house-rules` plugin uninstalls it there, so the hooks don't run twice.
2. Make an empty folder named `rethread` or `rethread-<suffix>` in Finder (`.DS_Store` aside, it must hold nothing).
3. Ask a Cowork session in the desktop app, with access to that folder, to set up your rethread folder. The plugin's `setup` skill writes `RETHREAD.md` at the folder's top, the file every session takes the rethread folder by (the `converse` skill, *Reach*), and makes the script copy (`AGENTS.md` *Scripts*). It refuses a folder named otherwise, one inside another rethread folder, and one that already holds files, and never overwrites a `BRAIN.md`.
4. Make Intake's Cowork project by the recipe, `prompts/adding-a-project.md`, with your rethread folder's `projects/intake` first in Context (make the folder if it isn't there) and the folder itself second. The `setup` skill offers to walk you through it.
5. End with the recipe's check (its step 9), in a new session of that project. Its `touch -c wiki/house-rules-check.md` in the rethread folder should be refused by the house rules, naming the `rethread` plugin and its version. If it runs instead, the folder is in the wrong place or under another name, or the plugin isn't installed. Setting up isn't done until it is refused. If it still runs once those are right, or any check in `plugins/rethread/hooks/README.md` *Installing them* goes another way, do what that section says.

A rethread folder set up already is never set up again: `setup` finds its `RETHREAD.md` or `BRAIN.md`, writes nothing, and only checks the script copy.

## Choosing a model

rethread uses whichever model you pick when you start a conversation; it can't switch for you.

- **A quick, clear question:** "is this email worth saving, save this link, what have I kept on this?" Sonnet: fast, and lighter on your limit.
- **An open discussion that may wander:** thinking a problem through, weighing a source against what you already think, working out where a project stands. Opus: it follows a meandering thread better, and keeping what you concluded comes at the end.

## Add-ons

An add-on (`GLOSSARY.md`) is a task skill a project may use, kept as a plugin of its own beside `rethread` and offered in the same marketplace, so you install it only if a project needs it. `rethread` holds the processes every project runs (saving, closing and the rest) and names no add-on. To add one, install it at claude.ai/plugins from the marketplace `rethread` came from, beside `rethread`: an add-on needs `rethread`, and says so where `rethread` isn't installed. What doing its work teaches is kept as a next step for the `rethread` project, like any skill's.

## Updating

There is nothing to run, unless a plugin was installed by upload, which a newer release zip updates (`skills/README.md` *The plugin*). Otherwise the plugin updates when it syncs, a few minutes after a change is released, and a new session reads the changed rules and skills (`AGENTS.md` *Where the rules are read from*). The first script a session runs remakes the rethread folder's script copy when the plugin's is newer (`AGENTS.md` *Scripts*). Content is never part of an update, so an update leaves it alone, projects included.

**The update of 2026-11-29** moved a task skill out of `rethread` into an add-on of its own (*Add-ons* above). Once `rethread` syncs, a session no longer has that skill until you install its add-on from the same marketplace.

**The update of 2026-11-28** renamed Intake's folder from `projects/brain-intake` to `projects/intake`, and the plugin's Intake instructions are read only for `projects/intake`. A rethread folder that still has `projects/brain-intake` renames it by the recipe's *Renaming a project* (`prompts/adding-a-project.md`): a Code session moves the folder, after a backup, and you repoint Intake's Cowork project in the app, under **Context**, with `projects/intake` first in place of `projects/brain-intake`. Until you do, a session in Intake may find no instructions, and one that saves under Intake may start a new `projects/intake` beside the old one.
