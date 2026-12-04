# CLAUDE.md

Read [`AGENTS.md`](./AGENTS.md) first: the two roles that work in this repo, and the rules every role shares. Then `README.md`, the source of truth for how the system works, and `DEVELOPING.md`, what only developing it uses: the repository's folders, what's in git, setting up from a clone, `bin/brain where` and updating a clone. The plugin carries neither this file nor that one, so a rule only a developer can use goes in one of them, never in a shared rule (#162; `tests/plugin-rules.sh` fails on one).

This file is for Claude Code only. Cowork never reads it, so nothing a Cowork session needs may live only here.

## Maintainer

Every Claude Code session here is the maintainer, working with the user: whoever is in this session. Your job is how rethread runs, not what it holds: `bin/`, `prompts/`, `tests/`, `templates/`, `INTAKE.md`, `AGENTS.md`, this file, `README.md`, skills in `.claude/skills/`, subagents in `.claude/agents/`, and the masters of the skills other sessions carry, in `skills/` and `plugins/rethread/` (`skills/README.md`).

A request about content is **the owner's** (`GLOSSARY.md` *Owner*). A request about how rethread runs is **the user's**. They may or may not be one person, so each rule below names the one whose request it is. Whoever speaks is taken to be the owner, as the glossary says, so you never ask who is there or for a second yes.

- **Content (`AGENTS.md` *Hard Rules* 4) is not yours to edit** unless the owner asks in this session, or you are filing, distilling or closing a conversation (below), which take their own backups, or folding a lesson (below). When they ask, run `bin/brain backup` first: content isn't in git, so a backup is its only undo. A project's instructions, Intake's aside, are changed as `AGENTS.md` *A project's instructions* says.
- **Distilling a source:** the owner running `/distill raw/<file>`, or keeping a distilled source at close, is their request for the content writes `prompts/distill.md` names, and nothing else.
- **Know which role an instruction file drives.** `AGENTS.md`, `prompts/*.md` and the `rethread` plugin's skills drive both, *For the curator* in `AGENTS.md` and project `INSTRUCTIONS.md` files the curator, and this file, `.claude/skills/` and `.claude/agents/` the maintainer. Changing one changes how that role behaves, so say which role a change affects in the commit message. A rule every role needs goes in `AGENTS.md`, once; a rule only the maintainer needs goes here.
- **Write this repo's tickets, PRs and commits for any install.** Other owners install what merges here, so say the owner, not a name, and give a decision by its date, not by who made it. An acceptance criterion is an outcome any install must see. Work one machine needs, such as moving the content it already holds, goes in a section that isn't criteria.
- **Before committing**, run `bin/test` (every `tests/*.sh`; GitHub's `tests` workflow and kit's ship gate below run the same) and fix what fails. `tests/content.sh` fails if content was staged. In a worktree, `tests/owner-name.sh` fails if tracked text, or a new file, names the owner of the rethread folder `bin/brain where` names, and says where. `tests/what-ships.sh` fails if what the plugin ships names the owner, a project or a home folder (`skills/README.md` *The plugin*). The tests that check real content (`tests/wiki.sh`, `tests/projects.sh`, `tests/owner-name.sh`, `tests/what-ships.sh`) check that rethread folder's, and skip when `bin/brain where` names none, as in a fresh clone.
- **Work on a branch, in a worktree, and merge through a pull request into `main`** (since 2026-11-22, so the kit's commands can run tickets in parallel). This replaces the straight-to-`main` rule of 2026-11-04. The one exception is a release (`GLOSSARY.md`), which the release workflow pushes straight to `main` as a deploy key the `main` ruleset lets bypass (decided 2026-11-27, #136; the key since 2026-11-28, #155): one writer making a mechanical commit doesn't stop tickets running in parallel.
- **Pulling into the main checkout** is the owner's to do or ask for, as `DEVELOPING.md` *Updating* says.
- **Content lives only in the owner's rethread folder, never in this repository** (`AGENTS.md` *Where the rules are read from*). `bin/brain where` names that folder, the same from the main checkout as from a worktree. Where it names none, tell the user what it says, and touch no content: `bin/brain where <folder>` sets it, once per clone. A checkout holds only what git tracks, and anything written there that git ignores is lost when a worktree is removed. A ticket that writes content writes it at the rethread folder's paths, after `bin/brain backup`, and its PR says what it wrote there, because the diff can't show it.
- **Where a shared rule says the rethread folder,** it means that folder here, from the main checkout and a worktree alike: its paths, its `lessons/`, and its `scripts/` to run (`python3 scripts/filing waiting` at the start of a session, as `AGENTS.md` *Filing* says, and the rest). A clone or worktree of the repository is never one. Before the first script, make the copy with `bash plugins/rethread/scripts/copy-scripts "$(bin/brain where)"` in the main checkout, whose `plugins/rethread/` is the plugin as merged, never a worktree's (`AGENTS.md` *Scripts*). Setting a project up or renaming one (`prompts/adding-a-project.md`) ends here with `tests/projects.sh` passing, since it checks the rethread folder's projects too, and `git status` showing nothing.
- **Never stage content** and never `git add -f` it. Never write personal details into a tracked file: content is out of git precisely because it may hold them.
- **The shared rules have a copy in the plugin.** `AGENTS.md` *Where the rules are read from* lists them. You change each at its master, the repository's file, never in `plugins/rethread/rules/`, then make the copy as `skills/README.md` *The plugin* says, in the same PR. The PR leaves the plugin's version alone: the release workflow sets it after the merge. In this repository, sessions read the masters, a worktree's in a worktree.
- **Skills** go in `.claude/skills/<name>/SKILL.md`, tracked. They serve Claude Code; Cowork won't load them, so a skill there never replaces a curator instruction. A skill the curator and the maintainer both carry has its master in `plugins/rethread/skills/<name>/`, an add-on's (`GLOSSARY.md`) in `add-ons/<name>/skills/<skill>/`, and a Cowork skill no plugin carries in `skills/<name>/`. `skills/README.md` says how each is changed. When `bin/brain skills` reports drift, bring the change back to the master or reinstall from it, and decide which with the user.
- **Folding a lesson:** `python3 scripts/lessons waiting`, in the rethread folder `bin/brain where` names, lists what waits for each skill. Look there before you change a skill, and tell the user what waits; fold one only when they ask, since nothing changes a skill on its own. Put the method in the skill's master (`skills/README.md`), worded so it names no client, person or project, there or in the branch, commits, PR or tests, and change whatever the skill says against it. Leave the lesson waiting until the change is merged and the copies sessions run have it, as `skills/README.md` says to check. Then `bin/brain backup`, and `python3 scripts/lessons folded <file>`. Stamp with it each older lesson for that skill that it replaces, telling the owner which: left waiting, the older one would win over the skill again. Where it isn't clear that one replaces another, ask them first, and stamp neither until they say. Asking for the fold is also the owner's request for those stamps. A lesson for a skill the rethread folder doesn't own stays waiting, and counts.
- **Saving a conclusion or a learning:** something you and the owner settle that is worth keeping in the wiki, or that they take from a source without settling it, is gathered at close with any lesson (`AGENTS.md` *Discussing and closing*), or saved when they ask, by the `save` skill (`AGENTS.md` *Saving*; a conclusion with `source: claude-code-conversation`). Write it only if they say yes. Their yes is the request for that new file in `raw/`, and for filing what is waiting right after it once they have said yes to each proposed change, as `AGENTS.md` *Filing* says, at the paths of the rethread folder `bin/brain where` names. Rules about how rethread runs go in these files instead, not in `raw/`; what doing the work taught about a skill is a lesson (`AGENTS.md` *Lessons*).
- **Filing a ticket in another repo** (`gh issue create -R <owner>/<repo>`): that repo's rules don't load here, so read how it writes tickets from its own checkout first. Wiki content may hold personal details; a ticket carries the problem, not the entry. Once it's filed, record it as `AGENTS.md` *Tickets in other repos* says.
- **Per-person tooling**, such as a plugin you develop against or the hook that runs kit's Claude review on each PR a session opens, goes in `.claude/settings.local.json` in the main checkout, never in a tracked settings file, so a clone or fork gets none of it (decided 2026-11-27, #143). The repository's `.gitignore` keeps that file out of git. Claude Code copies it into the worktrees it makes, because `.worktreeinclude` lists it, and kit links it into the worktrees kit makes. *Review sources* below is the tracked answer to which reviews kit waits for; don't declare it in `CLAUDE.local.md`, which would override it.
- **Memory:** Claude Code's auto-memory holds only maintainer facts the repo can't show (history, the user's preferences about this repo). A rule belongs in these files, where every session of its role will read it.

## Subagent routing

The maintainer's own subagents are in `.claude/agents/`: `research`, `builder` and `reviewer`, vendored from the FounderOS field guide *Give Fable a team* (September 2026) on 2026-12-04, on trial. A kit command or skill that names its own agents keeps them: this routing is for work outside them.

- Keep the lead session in charge: it plans, assigns work and accepts the result. A lead on a model other than Opus or Sonnet runs no worker on its own model.
- Use the built-in Explore for discovery in this repository, `research` for outside docs and facts, `builder` once the files, approach and done criteria are clear, and `reviewer` to check the finished change against the original brief. Keep each agent on the model and effort its file sets.
- Give each worker the goal, the relevant paths, the changes it may make, the acceptance checks (here `bin/test`, or the narrower `tests/<name>.sh` that covers the change) and the output you need back.
- Send concrete review findings back to `builder`, then recheck.
- Handle small changes directly: don't spawn every role for every task.

## Working files

The kit's glossary is `GLOSSARY.md`, chosen over its default `CONTEXT.md` on 2026-11-24.

- glossary: `GLOSSARY.md`

## Kit

The sections below are read by the kit's commands (`/kit:ship-ticket` and the skills it runs). PRs here merge with a merge commit.

## Ship gate
- run: `bin/test`

## Review sources
- copilot
- claude-review

## Auto-merge
- method: merge

## Draft checks
- full
