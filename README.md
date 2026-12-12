# Rethread

The owner (`GLOSSARY.md`) drops things into `/raw`. Their conclusions, and what they learn without settling it, become clean entries in `/wiki`; sources they saved are distilled into `/sources`. That's it.

**Wiki = background for the curator. Every claim is dated.**

The wiki's main reader is the curator, not the owner, who mostly talks to the curator with the wiki as background. The curator treats what it finds as true, so every claim carries the date it was true, and `wiki/INDEX.md` gives it a map for choosing which entries to open.

## Folders

A rethread folder is one folder on the Mac (*Setting up* below). It holds:

- `/raw` — where what the owner captures waits, one raw file each: conclusions, learnings and sources (*What waits in raw* below says which is which)
- `/wiki` — the owner's settled thinking, and what they have learned and not settled, labelled as that on each claim (`WIKI.md` *Learned claims*). Clean entries written by AI from conclusions and learnings, one topic per file
- `/sources` — distilled sources, one dated file per source, listed in `sources/INDEX.md`. Someone else's claims, kept apart from the wiki. `SOURCES.md` defines one.
- `/lessons` — what doing the work taught, one file per lesson in a folder named for the skill it improves. Each waits there, and is followed whenever that skill runs, until it is folded into the skill (`AGENTS.md` *Lessons*).
- `/wiki/INDEX.md` — the map of the wiki, one line per entry (`WIKI.md` *The index*)
- `/projects` — active work, one folder per project: `INSTRUCTIONS.md` (what is the project's own; `AGENTS.md` *For the curator* has the rest), `content/` (its README, decisions and outputs) and `next/` (its next steps, one file each; `AGENTS.md` *Next steps*). An install starts with Intake, whose folder is `projects/intake`, and its owner makes the rest. Intake's instructions are a shared rule, `INTAKE.md`, so its folder needs none of its own. A project is its `projects/<name>/` folder; the Cowork project is that folder registered in the app. The frontmatter at the top of each `INSTRUCTIONS.md` declares what its Cowork project needs (the recipe says what it holds). `prompts/adding-a-project.md` is the recipe: an Intake chat in Cowork can follow it to set a project up, and so can the maintainer.
- `/OWNER.md` — who the owner is, in their words (`AGENTS.md` *For the curator*). Each install has its own, made from `templates/OWNER.md`, and no update changes it.
- `/RETHREAD.md` — what marks this folder as a rethread folder, written by setup (*Setting up* below). Sessions take the rethread folder by it. A folder set up before the rename holds `BRAIN.md` instead, which marks it just the same; renaming it is never required.
- `/archive` — processed `/raw` files land here so the owner can see what's been handled: conclusions and learnings after translate, sources after they are distilled
- `/scripts` — the scripts sessions run against content (`scripts/filing` and the rest): a copy of the `rethread` plugin's `scripts/`, stamped with its version, which a session makes and remakes itself (`AGENTS.md` *Scripts*)
- `/backups` — the snapshots sessions take before they change content (*The undo* below)

The rules (this file, `AGENTS.md`, `GLOSSARY.md`, `WIKI.md`, `SOURCES.md`, Intake's instructions `INTAKE.md`, `prompts/` and `templates/`) aren't in the folder: they come with the `rethread` plugin, with its skills, its scripts and its hooks, the house rules, which refuse what a Cowork session may not do to the rethread folder and say why (`AGENTS.md` *Where the rules are read from*).

## The Loop

1. Capture into `/raw` (the `save` skill): a conclusion the owner settled, something they learned and want to keep, or a source with its content and their reason for saving it.
2. Talk a source through if the owner wants to (the `discuss` skill), in any project, with the wiki as background. It writes nothing. At the end they can close the conversation (the `close` skill): one list of what it hasn't kept yet (conclusions, learnings, lessons, next steps, distilled sources, a change to a project's README), they strike what they don't want, and say yes once.
3. Conclusions and learnings: the session that saved one files it right then, in Cowork or Claude Code, with nothing for the owner to run, once they have seen its proposed change, what it would add, rewrite or remove in the wiki, and said yes to it (`AGENTS.md` *Filing*). It files everything waiting, oldest first, each by `prompts/translate.md`: into the wiki, then to `/archive` with `scripts/archive-file`, checked with `python3 scripts/check-wiki`. `scripts/filing` holds the mechanics, and every session starts by saying what is waiting.
4. Sources: keep one at the close of a conversation that discussed it. The session follows `prompts/distill.md`: it takes a backup, writes a dated distilled source in `sources/`, cut down around the owner's reason, archives the original to `/archive`, and checks the result with `python3 scripts/check-sources`.
5. Lessons: one the owner keeps counts the next time its skill runs, with nothing for them to do. `python3 scripts/lessons waiting` lists those not yet folded into their skill, and the maintainer folds them into the skill when the owner asks. A curator can fold the lessons waiting for one skill into one lesson instead, when the owner asks (`AGENTS.md` *Lessons*).
6. Read the updated `/wiki` and `/sources`.
7. When the owner asks, a topic (over any period) or a project is examined (the `examine` skill): what they settled, what they learned and what sources say, kept apart, with themes, open questions, what went quiet and what may be stale. It writes nothing; what they keep goes through close.

Filing happens in Cowork and in Claude Code (decided 2026-11-24): its write limit is a rule the session follows, as distilling's is. Distilling at close works the same way (decided 2026-11-24, reversing #38's rule that it happens only in a Claude Code session).

Who does what: the curator works on the owner's content day to day, and the maintainer, with the user, changes how rethread runs (`GLOSSARY.md`). `AGENTS.md` has the table.

## What waits in raw

What waits in `/raw` is a conclusion, a learning or a source; filing is what happens to a conclusion or a learning, and distilling to a source. `GLOSSARY.md` defines them. Don't call any of them "raw", since `/raw` is only where they wait.

- A conclusion is dated when the owner decided, and only a later conclusion replaces it, never its age. Chat streams never enter the rethread folder; they stay in Cowork.
- The curator's thread files a conclusion into the project's README when the owner settles it; filing puts it into the wiki, and a decision also into the project's *Decisions* (`prompts/translate.md`).
- A learning is dated when its source said it, so it goes stale from that date as a source does. It goes only into the wiki, labelled as learned, until a conclusion settles it.
- A source is distilled (`prompts/distill.md`), never by translate, into a dated file in `/sources` (`SOURCES.md`), outside the wiki.
- A source keeps its content from the day it is saved, so any session can find and read it, distilled or not (`SOURCES.md` *Finding a saved source*). Saving a link fetches its page (decided 2026-11-24).

A file named `raw/note-*.md` is a conclusion, and `raw/learning-*.md` is a learning; everything else in `raw/` is a source. The `save` skill names them that way, and every role reads the name, not the contents, to tell them apart.

Distilled sources don't reach the wiki: it holds what the owner settled and, labelled on each claim, what they learned and haven't settled (decided 2026-11-24). A conclusion cites the sources it rests on, and a learning names the one it came from. Wiki entries written before this split (2026-11-24) may rest on sources directly; they stay where they are, unchanged.

## Prompts

Saving, discussing, closing and examining are skills, not prompts, since a session carries a skill with no reach, in Cowork in any project or Claude Code with the owner. A Claude Code session on the Mac becomes a project's curator by the `curate` skill, which asks the owner which project and reads it in as a Cowork session in that project starts, so a conversation can move between the two apps and carry on from what the project kept. `save` turns a source (transcript, email, web page, meeting summary, dropped file), a saved conclusion or a learning into a new file in `/raw`, and a lesson into one in `/lessons`; `discuss`, `close` and `examine` are in *The Loop* above.

| Prompt | What it does |
| --- | --- |
| `prompts/translate.md` | One conclusion or learning in `/raw` → `/wiki` (and, for a conclusion, its project), then → `/archive`; followed by the session that saved it (`AGENTS.md` *Filing*) |
| `prompts/distill.md` | One source in `/raw` → `/sources`, then → `/archive`; followed at the close of a conversation (the `close` skill) |
| `prompts/adding-a-project.md` | Setting a project up, or renaming one, in the rethread folder and in the Cowork app; followed from an Intake chat or in a Code session |

## Conventions

- `GLOSSARY.md` defines rethread's words. Every role reads it there.
- `WIKI.md` defines a wiki entry and `wiki/INDEX.md`, and says how to search them. Every role reads it there.
- Archive filenames are slugs with the date last: `some-note-2026-10-08.md`. `scripts/archive-file` names them.
- Nothing is ever deleted from `/raw` or `/archive` — only moved.
- No credentials in the wiki. Ever. The curator repeats what it reads there, and backups copy it.

## The undo

Content lives only in the rethread folder, on the Mac, because it can hold personal details. Nothing else keeps a history of it, so a backup is its undo. Filing takes one before each conclusion or learning, distilling before each source, and close before changing project READMEs; the curator takes one before changing `OWNER.md`, and any session before changing a project's instructions (`AGENTS.md` *A project's instructions*). Each is made with `python3 scripts/filing backup` and goes into the rethread folder's own `backups/`, because a Cowork session sees only the rethread folder; later snapshots leave that folder out, so they don't nest. To undo a run, restore from the snapshot taken just before it. Moves into `/archive` are never-overwrite and verified (`scripts/archive-file`), so nothing is lost even between backups.

## Setting up

A rethread folder is one folder on the Mac named `rethread` or `rethread-<suffix>` (`rethread-studio`, say), or, set up before the rename, `second-brain` or `second-brain-<suffix>`, anywhere on the Mac, spaces in its path included. The owner chooses the name, and may rename it later within that pattern. That name is how the house rules, the `rethread` plugin's hooks, know the rethread folder, since they see a session's calls and not the Mac (`plugins/rethread/hooks/README.md`, *Where the rethread folder is*). A folder named otherwise isn't guarded. Any folder in that pattern is taken for a rethread folder, so one that already holds someone else's files is never set up as one. The rethread folder's projects are folders inside it, in `projects/`. Every Cowork project connects that folder, so the folder a project connects is what says where the rethread folder is.

1. Install the account's plugin, `rethread`, at claude.ai/plugins. Where Claude can't reach the plugin marketplace, as in some managed builds of the desktop app, install it from a release zip (`GLOSSARY.md`) by Upload plugin instead, as `skills/README.md` *The plugin* says. Its hooks are the house rules, which guard the rethread folder (`plugins/rethread/hooks/README.md`), so there is nothing else to install. An account that installed the old `house-rules` plugin uninstalls it there, so the hooks don't run twice.
2. Make an empty folder named `rethread` or `rethread-<suffix>` in Finder (`.DS_Store` aside, it must hold nothing).
3. Ask a Cowork session in the desktop app, with access to that folder, to set up your rethread folder. The plugin's `setup` skill writes `RETHREAD.md` at the folder's top, the file every session takes the rethread folder by (the `save` skill, *Reach*), and makes the script copy (`AGENTS.md` *Scripts*). It refuses a folder named otherwise, one inside another rethread folder, and one that already holds files, and never overwrites a `BRAIN.md`.
4. Make Intake's Cowork project by the recipe, `prompts/adding-a-project.md`, with your rethread folder's `projects/intake` first in Context (make the folder if it isn't there) and the folder itself second. The `setup` skill offers to walk you through it.
5. End with the recipe's check (its step 9), in a new session of that project. Its `touch -c wiki/house-rules-check.md` in the rethread folder should be refused by the house rules, naming the `rethread` plugin and its version. If it runs instead, the folder is in the wrong place or under another name, or the plugin isn't installed. Setting up isn't done until it is refused. If it still runs once those are right, or any check in `plugins/rethread/hooks/README.md` *Installing them* goes another way, do what that section says.

A rethread folder set up already is never set up again: `setup` finds its `RETHREAD.md` or `BRAIN.md`, writes nothing, and only checks the script copy.

## Choosing a model

rethread uses whichever model you pick when you start a conversation; it can't switch for you.

- **A quick, clear question:** "is this email worth saving, save this link, what have I kept on this?" Sonnet: fast, and lighter on your limit.
- **An open discussion that may wander:** thinking a problem through, weighing a source against what you already think, working out where a project stands. Opus: it follows a meandering thread better, and keeping what you concluded comes at the end.

## Add-ons

An add-on (`GLOSSARY.md`) is a task skill a project may use, kept as a plugin of its own beside `rethread` and offered in the same marketplace, so you install it only if a project needs it. `rethread` holds the processes every project runs (saving, filing, closing and the rest) and names no add-on. To add one, install it at claude.ai/plugins from the marketplace `rethread` came from, beside `rethread`: an add-on needs `rethread`, and says so where `rethread` isn't installed. What doing its work teaches is kept in `/lessons` like any skill's.

## Updating

There is nothing to run, unless a plugin was installed by upload, which a newer release zip updates (`skills/README.md` *The plugin*). Otherwise the plugin updates when it syncs, a few minutes after a change is released, and a new session reads the changed rules and skills (`AGENTS.md` *Where the rules are read from*). The first script a session runs remakes the rethread folder's script copy when the plugin's is newer (`AGENTS.md` *Scripts*). Content is never part of an update, so an update leaves it alone, projects included.

**The update of 2026-11-29** moved a task skill out of `rethread` into an add-on of its own (*Add-ons* above). Once `rethread` syncs, a session no longer has that skill until you install its add-on from the same marketplace. Its lessons stay where they are and apply as before.

**The update of 2026-11-28** renamed Intake's folder from `projects/brain-intake` to `projects/intake`, and the plugin's Intake instructions are read only for `projects/intake`. A rethread folder that still has `projects/brain-intake` renames it by the recipe's *Renaming a project* (`prompts/adding-a-project.md`): a Code session moves the folder, after a backup, and you repoint Intake's Cowork project in the app, under **Context**, with `projects/intake` first in place of `projects/brain-intake`. Until you do, a session in Intake may find no instructions, and one that saves under Intake may start a new `projects/intake` beside the old one.
