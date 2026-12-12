# How rethread works

Rethread keeps the [[Owner|owner]]'s thinking in one folder on their Mac, the [[Rethread folder|rethread folder]]: what they save, what they settle, and what they learn. Sessions in Cowork and Claude Code read it as background and add to it only on the owner's yes.

This page shows how the parts move. It describes no rethread folder's content: the rules say what is true, and this page is built from them. Hover a dotted word for what the glossary says it means.

## The roles

A role is the job a session does, not the app it runs in. The owner is who rethread serves; the curator and the maintainer are the two jobs a session can do for them.

<!-- @terms: Owner, Curator, Maintainer -->

- A **curator** reads `AGENTS.md`, then its project's `INSTRUCTIONS.md`. In Cowork, a project's Instructions send it to the [[skill:read-first]] skill; in Claude Code, the [[skill:curate]] skill makes a session the curator of the project the owner picks.
- A **maintainer** reads `CLAUDE.md`, in rethread's development repository. It changes the rules, the scripts and the skills, through a pull request, and touches the owner's content only as the rules allow.

## Where the rules live

The rules every role shares (`AGENTS.md`, `GLOSSARY.md`, `README.md`, `WIKI.md`, `SOURCES.md`, `INTAKE.md`, `prompts/` and `templates/`) are [[Carried|carried]]: the rethread plugin brings a copy of each to every session, so a rethread folder holds none of them. The owner's content is [[Reached|reached]]: it stays in the rethread folder, and a session uses it only with [[Reach|reach]].

<!-- @cards -->
- **The plugin** carries the shared rules, its skills, its scripts and its hooks, the house rules, which refuse what a curator may not do to the rethread folder and say why.
- **The rethread folder** holds `raw/`, `wiki/`, `sources/`, `archive/`, `lessons/` and `projects/`, with its own copy of the plugin's scripts and the `backups/` that are content's undo.
- **The repository** holds the masters of the rules and the skills, and no content. A change merged there reaches every install when the plugin syncs.

## The loop

Everything the owner keeps enters the same way and is worked the same way, whichever app they are in.

<!-- @steps -->
1. **Capture.** The [[skill:save]] skill writes a new file: a source into `raw/`, where it stays as the owner gave it, and a lesson into `lessons/`.
2. **Talk it through.** The [[skill:discuss]] skill goes over a saved source with the wiki as background, and writes nothing.
3. **Close.** The [[skill:close]] skill gathers what the conversation hasn't kept into one list: the entries it would write, each as its [[Proposed change|proposed change]], sources not yet saved, lessons, next steps and README changes. The owner strikes what they don't want and says yes once.
4. **Write the entries.** On that yes, after a backup, each [[Entry|entry]] is written as it was shown, every claim tagged as decided by the owner or as said by a named source. Nothing waits in between, and a no leaves the wiki as it was.
5. **Follow the lessons.** A lesson counts the next time its skill runs, until it is folded into the skill.
6. **Examine.** When the owner asks, the [[skill:examine]] skill looks back over a topic or a project, and writes nothing.

## What is kept

Four kinds of thing are kept. A conclusion and a learning are claims in a wiki entry, a source stays in `raw/`, and a lesson in `lessons/`; each has its own yes, its own date, and its own way of being replaced.

<!-- @lifecycle -->
| Kind | Who says yes | Dated | Kept in | Written by | Ends up | Replaced by |
|---|---|---|---|---|---|---|
| [[Conclusion]] | The owner, to the proposed change of the entry it goes into. At close one yes covers the list. | When the owner decided it. | The [[Entry\|entry]] it bears on, as a claim tagged as decided. | The session that had the conversation, at close or when the owner asks, after a backup. | In the entry, and under the project README's *Decisions* if it is a [[Decision\|decision]]. | Only a later claim the owner decided, never its age. |
| [[Learning]] | The owner, to the proposed change of the entry it goes into, as for a conclusion. | When its source said it, or when the source was saved where that isn't known. | The entry it bears on, as a claim tagged with its source and that date. | As a conclusion is. | In the entry, linking its source, and never under *Decisions*. | Never by another source's claim. The owner settling it adds a claim tagged as decided beside it. |
| [[Lesson]] | The owner, to keeping it. It is folded only when they ask. | When it was kept. A fold stamps it `folded:`. | `lessons/<skill>/`, followed whenever that skill runs. | Folding: the maintainer folds it into the skill's master, or a curator folds a skill's lessons into one. | The maintainer's fold: as method in the skill's master, with no client or project details. A curator's fold: one new lesson for that skill, which stays unchanged. Either way the file stays, stamped `folded:`. | A later lesson wins over it; a fold replaces those it stamps. |
| [[Source]] | The owner, to saving it with their reason. | Its claims, when the source said them, or when it was captured where that isn't known. | `raw/`, as the owner gave it. | The save skill, before it is discussed. | Where it was saved, linked from the claims taken from it. No separate distilled file is made. | Never. A newer claim stays beside it, dated, and examining points at both. |

> The wiki holds what the owner settled, and what they took from sources without settling it, each claim tagged as one or the other with the date it was true, so a session weighs it by that date. The sources themselves stay in `raw/`, as the owner gave them.

## Lessons

What the owner settles or learns builds the wiki; lessons build the skills. A lesson is what doing the work taught about doing it better, and it belongs to the skill for that work.

### How one accrues

<!-- @steps -->
1. **The work teaches something.** A run of a skill goes worse than it could have, and the owner sees how it should go.
2. **The owner keeps it.** At close, or when they ask, the [[skill:save]] skill writes it as one file in `lessons/<skill>/`, with no client, personal or project details.
3. **It wins from the next run.** Every run of that skill first reads the lessons waiting for it. Where a lesson and the skill disagree, the lesson wins, and between two lessons the later one does.

### How one is folded

The maintainer folds a lesson into its skill only when the owner asks, since nothing changes a skill on its own.

<!-- @steps -->
1. **See what waits.** `python3 scripts/lessons waiting` lists every lesson not yet folded, by skill.
2. **Change the skill's master.** The method goes into the master in a pull request, worded so it names no client, person or project.
3. **Wait for the copies.** The lesson stays waiting until the change is merged and the copies sessions run have it.
4. **Stamp it.** After a backup, `python3 scripts/lessons folded` stamps the lesson, and each older lesson for that skill it replaces, `folded:` with the day.

A curator can also fold the lessons waiting for one skill into one new lesson, when the owner asks. That tidies the owner's content and never changes the skill.

## Projects

A project is its folder, `projects/<name>/`, in the rethread folder: its `INSTRUCTIONS.md`, which holds only what is the project's own, and its `content/`, where its README and what it makes live. The Cowork project is that folder registered in the app. An install starts with Intake, whose instructions are a shared rule, and the owner makes the rest from an Intake chat, or the maintainer with the [[skill:new-project]] skill, both following `prompts/adding-a-project.md`.

### The declaration

The frontmatter at the top of a project's `INSTRUCTIONS.md` declares what its Cowork project needs, so the folder shows it without opening the app. It lists only what is the project's own.

<!-- @cards -->
- `name` and `description`: what the app's Create a project dialog asks for. The description is one sentence, used only to route tasks.
- `account_memory`: `on` or `off`. On lets what the project learns surface in chats outside it, so a project holding sensitive details is `off`.
- `mounts`: the Context folders it needs beyond the two every project has, in order.
- `connectors` and `skills`: what its sessions rely on. Each skill is listed as `<name>: <home>`, saying where it is maintained; none of the plugin's skills is listed.

Anything else that keeps a project from something (what it doesn't do, read, mount or say) is a boundary, and the instructions are changed only when the owner asks for that change.

### Three READMEs

<!-- @cards -->
- **The repository's `README.md`** is the source of truth for how rethread works, and a shared rule.
- **The plugin's `README.md`** is for an owner who has only a release zip: what Rethread is, how to set it up and how to update it.
- **A project's `content/README.md`** is that project's memory: where it stands, its *Decisions*, and its open [[Next step|next steps]].

## Skills

A skill holds a method, and is carried by the session. Each one below says, in its own words, when it is used.

<!-- @skills -->

## Glossary

Every word the rules use for the rethread folder's things, as `GLOSSARY.md` defines it.

<!-- @glossary -->
