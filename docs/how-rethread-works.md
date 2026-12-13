# How rethread works

Rethread keeps the [[Owner|owner]]'s thinking in one folder on their Mac, the [[Rethread folder|rethread folder]]: what they save, what they settle, and what they learn. Sessions in Cowork and Claude Code read it as background and add to it only on the owner's yes.

This page shows how the parts move. It describes no rethread folder's content: the rules say what is true, and this page is built from them. Hover a dotted word for what the glossary says it means.

## The roles

A role is the job a session does, not the app it runs in (`AGENTS.md` *Two roles*). The owner is who rethread serves; the curator and the maintainer are the two jobs a session can do for them.

<!-- @terms: Owner -->

- A **curator** reads `AGENTS.md`, then its project's `INSTRUCTIONS.md`. In Cowork, a project's Instructions send it to the [[skill:read-first]] skill; in Claude Code, the [[skill:curate]] skill makes a session the curator of the project the owner picks.
- A **maintainer** reads `CLAUDE.md`, in rethread's development repository. It changes the rules, the scripts and the skills, through a pull request, and touches the owner's content only as the rules allow.

## Where the rules live

The rules every role shares (`AGENTS.md`, `GLOSSARY.md`, `README.md`, `WIKI.md`, `SOURCES.md`, `INTAKE.md`, `prompts/` and `templates/`) come with the session: the rethread plugin brings a copy of each to every session, so a rethread folder holds none of them. The owner's content does not: it stays in the rethread folder, and a session uses it only where it can reach that folder (`README.md` *Where a session runs*).

<!-- @cards -->
- **The plugin** carries the shared rules, its skills, its scripts and its hooks, the house rules, which refuse what a curator may not do to the rethread folder and say why.
- **The rethread folder** holds `raw/`, `wiki/`, `sources/`, `archive/` and `projects/`, with its own copy of the plugin's scripts and the `backups/` that are content's undo.
- **The repository** holds the masters of the rules and the skills, and no content. A change merged there reaches every install when the plugin syncs.

## The loop

Everything the owner keeps enters the same way and is worked the same way, whichever app they are in.

<!-- @steps -->
1. **Bring a source.** The [[skill:converse]] skill, which leads every conversation, reads it at once and writes it into `raw/` right then, without asking, where it stays as the owner gave it.
2. **Talk it through.** The same skill goes over it with the wiki as background and outside facts looked up with their dates, and asks nothing to be kept.
3. **Close.** The [[skill:close]] skill gathers what the conversation hasn't kept into one list: the entries it would write, each shown as what it would write there with the earlier wording beside the new, sources not yet saved, next steps and README changes. The owner strikes what they don't want and says yes once.
4. **Write the entries.** On that yes, after a backup, each [[Entry|entry]] is written as it was shown, every claim tagged as decided by the owner or as said by a named source. Nothing waits in between, and a no leaves the wiki as it was.
5. **Improve rethread.** What the work taught about how rethread or one of its skills should work is kept at close as a next step for the `rethread` project, and reaches the skill when its maintainer's change is released.
6. **Look back.** When the owner asks what they have on a topic or where a project stands, the converse skill looks back over it, and writes nothing. A task an installed add-on covers is handed to that add-on.

## What is kept

Three kinds of thing are kept: entries in `wiki/`, sources in `raw/`, and next steps in a project's `next/`. Each has its own yes, its own date, and its own way of being replaced.

<!-- @lifecycle -->
| Kind | Who says yes | Dated | Kept in | Written by | Ends up | Replaced by |
|---|---|---|---|---|---|---|
| [[Entry]] | The owner, to what it would write, shown with the earlier wording beside the new. At close one yes covers the list. | Each claim by its tag: when the owner decided it, or when its source said it (or was saved, where that isn't known). | `wiki/`, one topic per entry, each claim tagged as decided by the owner or with its source. | The session that had the conversation, at close, after a backup. Asking to keep something sooner is a close. | Read as background. A decision is also under the project README's *Decisions*. | A claim the owner decided, only by a later one they decide, never by its age. A source's claim, never by another source's: the owner settling it adds a claim tagged as decided beside it. |
| [[Source]] | No yes: bringing it is the request. | Its claims, when the source said them, or when it was captured where that isn't known. | `raw/`, as the owner gave it. | The converse skill, as it is brought. | Where it was saved, linked from the claims taken from it. No separate distilled file is made. | Never. A newer claim stays beside it, dated, and looking back points at both. |
| [[Next step]] | The owner, at close, to the step in their words. | When it was opened, and when it was closed. | Its project's `next/`, one file each. | The session that had the conversation, at close. | Open until the owner says it is done or dropped, and its file stays as the record. | Never. Only its status changes, on the owner's word. |

> The wiki holds what the owner settled, and what they took from sources without settling it, each claim tagged as one or the other with the date it was true, so a session weighs it by that date. The sources themselves stay in `raw/`, as the owner gave them.

## What the work teaches

What doing the work taught about how rethread or one of its skills should work is a [[Next step|next step]] for the `rethread` project, kept in `projects/rethread/next/` like any other. Nothing kept in the rethread folder changes a skill: a skill changes at its master, and reaches sessions when that change is released.

<!-- @steps -->
1. **The work teaches something.** A run of a skill goes worse than it could have, and the owner sees how it should go.
2. **The owner keeps it at close.** The [[skill:close]] skill offers it as a step for the `rethread` project, naming the skill, with no client, personal or project details. The first one kept sets that project up.
3. **The maintainer takes it up.** Before changing a skill, the maintainer reads the open steps that name it, and changes the skill's master in a pull request.
4. **The owner closes it.** Once the change is released, the maintainer tells the owner, and the step is closed on their word.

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
- **A project's `content/README.md`** is that project's memory: where it stands and its *Decisions*. Its [[Next step|next steps]] are files of their own, in the project's `next/`.

## Skills

A skill holds a method, and is carried by the session. Each one below says, in its own words, when it is used.

<!-- @skills -->

## Glossary

The seven words every role uses for what the rethread folder keeps, as `GLOSSARY.md` defines them.

<!-- @glossary -->
