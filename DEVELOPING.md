# Developing the rethread folder

This is for whoever develops the rethread folder, in a clone of its repository: the maintainer (`CLAUDE.md`) and the user they work with. The `rethread` plugin doesn't carry it, because an owner who installs only the plugin has no clone and can use none of it (#162). How the rethread folder itself works, for every install, is `plugins/rethread/rules/README.md`. The shared rules live once, in the plugin's `rules/` (`plugins/rethread/rules/`), and this file cites each by its full path there; the repository's own `README.md` is its front page.

## The repository's folders

Beside the plugin, which holds the shared rules (`plugins/rethread/rules/AGENTS.md` *Where the rules are read from*), the repository holds what only developing and releasing it uses:

- `/skills` — the masters of the Cowork skills rethread owns that no plugin carries. `skills/README.md` says where every skill a project uses is maintained, and `bin/brain skills` reports an installed copy that has drifted.
- `/plugins` — Rethread's own plugin, listed in the marketplace (`.claude-plugin/marketplace.json`) with the add-ons beside it (`/add-ons`). `rethread` carries rethread's general skills: `converse`, `close`, `curate`, `read-first` and `setup`, and the scripts sessions run, in its `scripts/`; `skills/README.md` says where it loads and how it is installed and updated. It also carries the shared rules, in `rules/`, which is where every session reads them, `prompts/` and `templates/` among them. Each lives there once, and is edited there (decided 2026-12-13, #63). Its hooks, the house rules (`plugins/rethread/hooks/`), refuse what a Cowork session may not do to the rethread folder and say why (#1); their README says what they refuse, what they can't, and how to check them. A second hook there tells the owner when a project's Instructions still hold an earlier line (#39).
- `/add-ons` — the add-ons (`plugins/rethread/rules/README.md` *Add-ons*), one plugin each, at `add-ons/<name>/`, with its own `.claude-plugin/plugin.json` and its skills in `skills/`: `make-video` is the first. Each is listed in the same marketplace as `rethread`, carries no rules or hooks of its own, and is released with a version of its own (`skills/README.md` *Add-ons*). `rethread`'s folder names none of them (`tests/add-ons.sh`).
- `/bin` — the scripts the maintainer and the owner run from the repository (`bin/brain`, `bin/test` and the rest)
- `/tests` — what `bin/test` runs. `tests/projects.sh` checks every project folder has a declaration, Intake's in `plugins/rethread/rules/INTAKE.md`, and reports a rule a project's instructions copied from `plugins/rethread/rules/AGENTS.md`; `tests/archive-file.sh` tests `scripts/archive-file`.
- `.claude/skills/` — the maintainer's own skills, such as `new-project`, which follows `plugins/rethread/rules/prompts/adding-a-project.md` in Claude Code.
- `.claude/agents/` — the maintainer's own subagents, `research`, `builder` and `reviewer`, kept as the field guide they came from wrote them, except that `research` looks up docs by web search and fetch instead of the `ctx7` tool, which runs a package from npm (#42); `CLAUDE.md` *Subagent routing* says when each is used. Claude Code loads them when a session starts, so a session already running doesn't have one added after it started.

`bin/brain help` lists its commands (backup, publish, skills). None of them starts an agent. `bin/brain` runs from a terminal or the Claude Desktop Code tab (as `! bin/brain <command>` there, confirmed 2026-11-22).

## What's in git

Git holds how rethread runs: `bin/`, `skills/`, `plugins/` and their marketplace, the shared rules among them (`plugins/rethread/rules/`, Intake's instructions, `INTAKE.md`, included), `tests/`, and the instruction files. It lives on GitHub (private). Content is gitignored and lives only on the Mac, because it can hold personal details that shouldn't sit on GitHub even in a private repo: `/raw`, `/wiki`, `/archive`, `/sources`, `/OWNER.md`, `/BRAIN.md`, the script copy `/scripts`, every project's folder (`/projects`), and any `site/` the retired `bin/brain publish` rendered. That was decided on 2026-11-04.

Intake's instructions are in git, as the shared rule `plugins/rethread/rules/INTAKE.md` rather than in its folder, since Intake is part of how rethread runs, and nothing under `projects/` is (decided 2026-11-28, #163). Every other project's are content, with a backup as the undo (decided 2026-11-25, in place of the decision of 2026-11-23, which kept each project's in git). A project's name and purpose can themselves be personal, and whoever installed the rethread folder would get someone else's projects. The update that made this change has steps of its own (*Updating* below).

`.gitignore` ignores all of `projects/`, so a file dropped at a project's root stays out of git too. Anything a project makes belongs in its `content/`. `tests/content.sh` fails if git ever tracks content.

So for content, git is not the history or the undo: a backup is (`plugins/rethread/rules/README.md` *The undo*). `bin/brain backup` writes a dated snapshot of the whole rethread folder, the one `bin/brain where` names, to `~/Backups`. The name ends in the folder's own: `second-brain-<date>-<time>_<folder>.tgz`. A rethread folder is named `second-brain` or `second-brain-<suffix>` (`plugins/rethread/rules/README.md` *Setting up*), so two rethread folders' backups may share a name: keep each rethread folder's in a folder of its own (`BRAIN_BACKUP_DIR`). One with no `_<folder>` is from before the update that added it (decided 2026-11-25). The maintainer takes one before writing content in the rethread folder, unless what it runs takes its own (`CLAUDE.md`).

Changes to how rethread runs are committed. Each one reaches `main` through a pull request, and GitHub's `tests` workflow runs `bin/test` (every `tests/*.sh`, on a checkout with no content) on it.

## Setting up from a clone

An owner sets up with only the plugin (`plugins/rethread/rules/README.md` *Setting up*). A rethread folder can also be a clone:

1. Clone `rranauro/rethread`, rethread's repository on GitHub, into a folder named `rethread` or `rethread-<suffix>`, wherever you keep it. A clone already in a `second-brain` or `second-brain-<suffix>` folder stays valid.
2. In that folder, run `bin/brain setup`, from a terminal or the Claude Desktop Code tab. It writes `RETHREAD.md` at the folder's top, the file every session takes the rethread folder by (the `converse` skill, *Reach*), makes the script copy (`plugins/rethread/rules/AGENTS.md` *Scripts*), and makes an empty `projects/intake`, Intake's folder. It refuses a folder named otherwise, a worktree and a copy, and never overwrites a `BRAIN.md`. It also refuses a folder with no `BRAIN.md` that holds files that are neither rethread's repository nor its content, so it never takes over a folder someone already keeps: it offers another name in the pattern, and says the house rules will refuse Cowork writes in that folder too until it is renamed out of the pattern.
3. Install the plugin, make Intake and run the guard check, as `plugins/rethread/rules/README.md` *Setting up* says in its steps 1, 4 and 5 (`skills/README.md` *The plugin* says how the account's marketplace is set up).

A rethread folder that is a clone also holds the shared rules, at `plugins/rethread/rules/`. A Cowork session there reads them from the installed plugin, as every install does; a Claude Code session in the repository reads them at `plugins/rethread/rules/` in its checkout, a worktree's in a worktree, since they are what it is changing (`plugins/rethread/rules/AGENTS.md` *Where the rules are read from*).

**A rethread folder set up before `BRAIN.md`** (#93) is already in a folder named `second-brain`, at `~/dev`. It needs step 2 alone, and `bin/brain setup` arrives with the update that needs it, so pull and set up in one line:

```sh
bin/brain backup && git pull --ff-only && bin/brain setup
```

Between the account's plugins taking the new skills and that line, a session finds no rethread folder: it asks for the folder and saves nothing, so nothing is written in the wrong place. To leave no such gap, run setup from the update's branch before it merges, `git fetch origin && git switch --detach origin/<branch> && bin/brain setup && git switch main`, after a backup. Switching back leaves `BRAIN.md`, and the skills from before the update ignore it. Until the update merges, `main`'s `.gitignore` doesn't name `BRAIN.md`, so `git status` shows it as untracked: don't add it. It is ignored once you pull the update.

A project made before its read-first line named the plugin's rules, whose line reads AGENTS.md "in the second-brain folder", works only where the folder is a clone of rethread's repository: paste the line in `plugins/rethread/rules/prompts/adding-a-project.md` step 4 in its place.

## Developing in a clone

Developing the rethread folder happens in a clone that holds no content: the rethread folder is elsewhere on the Mac, and the clone finds it. Run `bin/brain where <folder>` once in the clone, with the folder that holds `RETHREAD.md` or `BRAIN.md`. It is kept in the clone's git config, so the main checkout and every worktree of it find the same folder. `bin/brain where` then names it, and `backup`, `publish` and `skills` work on it. Where it names none, those commands say so and do nothing, and the tests that check real content skip (decided 2026-11-27, #140). A clone that `bin/brain setup` marks as a rethread folder names itself, unless another folder is already set.

## Updating

An owner's install updates when the plugin syncs (`plugins/rethread/rules/README.md` *Updating*). A rethread folder that is a clone also takes the repository's updates, which are the owner's to pull, in the rethread folder, after a backup. Run `git ls-files projects` first. If it lists an `INSTRUCTIONS.md` beside Intake's, go to *The update of 2026-11-25* below. If it lists `projects/brain-intake/INSTRUCTIONS.md`, read *The update of 2026-11-28* too. Otherwise:

```sh
bin/brain backup && git pull --ff-only
```

Content isn't tracked, so an update leaves it alone, projects included. Afterwards, `tests/projects.sh` says whether a project's declaration no longer fits.

**The update of 2026-11-28** renamed Intake's folder from `projects/brain-intake` to `projects/intake`, and took the last of `projects/` out of git: Intake's instructions are now the shared rule `plugins/rethread/rules/INTAKE.md`, which the plugin carries, and the recipe is `plugins/rethread/rules/prompts/adding-a-project.md`. Pulling it deletes the tracked copy of Intake's instructions, `projects/brain-intake/INSTRUCTIONS.md`, from the rethread folder, and nothing of yours: Intake's `content/` stays where it is, and sessions read Intake's instructions from the plugin (`plugins/rethread/rules/AGENTS.md` *For the curator*). Then rename the folder by the recipe's *Renaming a project*: Claude Code moves `projects/brain-intake` to `projects/intake` in the rethread folder, after a backup, and you repoint Intake's Cowork project in the app, under **Context**, with `projects/intake` first in place of `projects/brain-intake`. Until you do, Intake's project reads a folder that holds its `content/` but no instructions, and the plugin's are read only for `projects/intake`, so a session there may find none; and a session that saves under Intake may start a new `projects/intake` beside the old one.

**The update of 2026-11-25** took every project but Intake out of git, and git deletes such a file from any checkout that pulls the removal. This packs the projects' instructions aside, updates, and unpacks them as they were, changes of your own included:

```sh
kept="$(mktemp)"
bin/brain backup && git fetch origin &&
  tar -cf "$kept" --exclude 'projects/brain-intake/*' projects/*/INSTRUCTIONS.md && {
    git checkout -q HEAD -- 'projects/*/INSTRUCTIONS.md' ':!projects/brain-intake' && git merge --ff-only origin/main
    updated=$?
    tar -xf "$kept" && [ $updated = 0 ]
  }
```

If git refuses the update, it says why, and no project is lost.

Pulled it the usual way? Before anything else in that folder, put them back with this, or from the backup:

```sh
git diff -z --name-only --diff-filter=D ORIG_HEAD HEAD -- 'projects/*/INSTRUCTIONS.md' |
  xargs -0 git restore --source=ORIG_HEAD --worktree --
```

From then on, don't check out a commit from before that update in the rethread folder: git overwrites your projects' instructions with the copies it had then, and deletes them on the way back. Look at one in a worktree instead.
