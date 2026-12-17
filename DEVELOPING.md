# Developing the rethread folder

This is for whoever develops the rethread folder, in a clone of its repository: the maintainer (`CLAUDE.md`) and the user they work with. The `rethread` plugin doesn't carry it, because an owner who installs only the plugin has no clone and can use none of it (#162). How the rethread folder itself works, for every install, is `plugins/rethread/rules/README.md`. The shared rules live once, in the plugin's `rules/` (`plugins/rethread/rules/`), and this file cites each by its full path there; the repository's own `README.md` is its front page.

## The repository's folders

Beside the plugin, which holds the shared rules (`plugins/rethread/rules/AGENTS.md` *Where the rules are read from*), the repository holds what only developing and releasing it uses:

- `/plugins` — every plugin the marketplace (`.claude-plugin/marketplace.json`) lists, one folder each: Rethread's own, `plugins/rethread/`, and the add-ons beside it. `rethread` carries rethread's general skills: `converse`, `close`, `curate`, `read-first` and `setup`, and the scripts sessions run, in its `scripts/`; *The plugin* below says where it loads and how it is installed and updated. *Skills* below says where every skill a project uses is maintained, and `bin/brain skills` reports an installed copy that has drifted. It also carries the shared rules, in `rules/`, which is where every session reads them, `prompts/` and `templates/` among them. Each lives there once, and is edited there (decided 2026-12-13, #63). Its hooks, the house rules (`plugins/rethread/hooks/`), refuse what a Cowork session may not do to the rethread folder and say why (#1); their README says what they refuse, what they can't, and how to check them. A second hook there tells the owner when a project's Instructions still hold an earlier line (#39). The add-ons (`plugins/rethread/rules/README.md` *Add-ons*) are one plugin each, at `plugins/<name>/`, with its own `.claude-plugin/plugin.json` and its skills in `skills/`: `make-video` is the first. Each is listed in the same marketplace as `rethread`, carries no rules or hooks of its own, and is released with a version of its own (*Add-ons* below). `rethread`'s folder names none of them (`tests/add-ons.sh`).
- `/bin` — the scripts the maintainer and the owner run from the repository (`bin/brain`, `bin/test` and the rest)
- `/tests` — what `bin/test` runs. `tests/projects.sh` checks every project folder has a declaration, Intake's in `plugins/rethread/rules/INTAKE.md`, and reports a rule a project's instructions copied from `plugins/rethread/rules/AGENTS.md`; `tests/archive-file.sh` tests `scripts/archive-file`.
- `.claude/skills/` — the maintainer's own skills, such as `new-project`, which follows `plugins/rethread/rules/prompts/adding-a-project.md` in Claude Code.
- `.claude/agents/` — the maintainer's own subagents, `research`, `builder` and `reviewer`, kept as the field guide they came from wrote them, except that `research` looks up docs by web search and fetch instead of the `ctx7` tool, which runs a package from npm (#42); `CLAUDE.md` *Subagent routing* says when each is used. Claude Code loads them when a session starts, so a session already running doesn't have one added after it started.

`bin/brain help` lists its commands (backup, publish, skills). None of them starts an agent. `bin/brain` runs from a terminal or the Claude Desktop Code tab (as `! bin/brain <command>` there, confirmed 2026-11-22).

## What's in git

Git holds how rethread runs: `bin/`, `plugins/` and their marketplace, the shared rules among them (`plugins/rethread/rules/`, Intake's instructions, `INTAKE.md`, included), `tests/`, and the instruction files. It lives on GitHub (private). Content is gitignored and lives only on the Mac, because it can hold personal details that shouldn't sit on GitHub even in a private repo: `/raw`, `/wiki`, `/archive`, `/sources`, `/OWNER.md`, `/BRAIN.md`, the script copy `/scripts`, every project's folder (`/projects`), and any `site/` the retired `bin/brain publish` rendered. That was decided on 2026-11-04.

Intake's instructions are in git, as the shared rule `plugins/rethread/rules/INTAKE.md` rather than in its folder, since Intake is part of how rethread runs, and nothing under `projects/` is (decided 2026-11-28, #163). Every other project's are content, with a backup as the undo (decided 2026-11-25, in place of the decision of 2026-11-23, which kept each project's in git). A project's name and purpose can themselves be personal, and whoever installed the rethread folder would get someone else's projects. The update that made this change has steps of its own (*Updating* below).

`.gitignore` ignores all of `projects/`, so a file dropped at a project's root stays out of git too. Anything a project makes belongs in its `content/`. `tests/content.sh` fails if git ever tracks content.

So for content, git is not the history or the undo: a backup is (`plugins/rethread/rules/README.md` *The undo*). `bin/brain backup` writes a dated snapshot of the whole rethread folder, the one `bin/brain where` names, to `~/Backups`. The name ends in the folder's own: `second-brain-<date>-<time>_<folder>.tgz`. A rethread folder is named `second-brain` or `second-brain-<suffix>` (`plugins/rethread/rules/README.md` *Setting up*), so two rethread folders' backups may share a name: keep each rethread folder's in a folder of its own (`BRAIN_BACKUP_DIR`). One with no `_<folder>` is from before the update that added it (decided 2026-11-25). The maintainer takes one before writing content in the rethread folder, unless what it runs takes its own (`CLAUDE.md`).

Changes to how rethread runs are committed. Each one reaches `main` through a pull request, and GitHub's `tests` workflow runs `bin/test` (every `tests/*.sh`, on a checkout with no content) on it.

## Setting up from a clone

An owner sets up with only the plugin (`plugins/rethread/README.md` *Setting it up*). A rethread folder can also be a clone:

1. Clone `rranauro/rethread`, rethread's repository on GitHub, into a folder named `rethread` or `rethread-<suffix>`, wherever you keep it. A clone already in a `second-brain` or `second-brain-<suffix>` folder stays valid.
2. In that folder, run `bin/brain setup`, from a terminal or the Claude Desktop Code tab. It writes `RETHREAD.md` at the folder's top, the file every session takes the rethread folder by (the `converse` skill, *Reach*), makes the script copy (`plugins/rethread/rules/AGENTS.md` *Scripts*), and makes an empty `projects/intake`, Intake's folder. It refuses a folder named otherwise, a worktree and a copy, and never overwrites a `BRAIN.md`. It also refuses a folder with no `BRAIN.md` that holds files that are neither rethread's repository nor its content, so it never takes over a folder someone already keeps: it offers another name in the pattern, and says the house rules will refuse Cowork writes in that folder too until it is renamed out of the pattern.
3. Install the plugin, make Intake and run the guard check, as `plugins/rethread/README.md` *Setting it up* says in its steps 1, 4 and 5 (*The plugin* below says how the account's marketplace is set up).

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

## Skills

Cowork skills run from the owner's account, not from this repo. A skill rethread owns still has one **master**, the copy they can find, see the history of, and change on purpose. Every installed copy is a copy of that master.

A skill is general. A project names the skills it uses, and a skill never names a project, so it can't go stale when one is renamed. It holds the method, carried by the session; content is reached, so a skill with no reach says plainly what it can't do (decided 2026-11-24).

These are Cowork's skills, and the ones Cowork and Claude Code share. Claude Code's own skills are in `.claude/skills/`, where every Claude Code session here loads them; a Cowork skill kept there would load into the wrong role.

**Where a skill is maintained.** A skill every project uses is in the plugin: its master is `plugins/rethread/skills/<name>/`, and the plugin carries it (*The plugin* below). It is tracked, and goes to every session on the account, so it holds no private details. This is where a new general skill goes, and adding it there is all it takes: that folder is the list, so no project declares what is in it.

A task skill a project may use, rather than a process every project runs, is an add-on (`README.md` *Add-ons*): its master is `plugins/<name>/skills/<skill>/`, in a plugin of its own (*Add-ons* below), and an owner installs it only if they want it. No project declares it either.

Each project's declaration lists the skills it uses beyond those as `<name>: <home>` (`prompts/adding-a-project.md`, *The declaration*):

- `content`: the master is `projects/<project>/content/skills/<name>/`. Use this for a skill that may hold private details, such as client names or pricing. It is gitignored like the rest of `content/`, so it never lands in a tracked file. `bin/brain backup` is its undo.
- anything else: who maintains it, in a few words (for example `Anthropic, built in`). The rethread folder doesn't own it, so there is no master here.

A skill has one master. Every project that uses it declares the same home, and a `content` skill belongs to one project. `tests/projects.sh` fails a skill with no home, a skill two declarations give two masters, a declaration that gives `repo`, which is no longer a home (#64), and a declaration that lists a skill the plugin carries. `bin/brain skills` reports two masters rather than picking one.

## The plugin

`rethread` carries rethread's general skills (`converse`, `close`, `curate`, `read-first` and `setup`) to Cowork sessions, iPhone included, and to Claude Code sessions on the Mac, and the house rules, its hooks (*Its hooks* below). This is the one place that says how it is installed, updated and checked.

Two words for how it ships. A **release** is the commit on `main` that sets the next version of each plugin the marketplace lists that changed since its own last release, after the change merged: only the release workflow makes one, and a PR never sets a version (*Its version is set after the merge* below). A **release zip** is one plugin at one version, as a zip an owner downloads from the repository's GitHub Releases page and uploads to Claude where the marketplace can't be reached: each version has one, published after it is set and never replaced. Don't call a release zip a release, a package or a bundle.

**Installing it, once for the account** (found 2026-11-24, #58):

1. The Claude GitHub App needs access to rethread's private repository, `rranauro/rethread`. Without it, adding the marketplace says "Repository not found."
2. At claude.ai/plugins, add `rranauro/rethread` as a marketplace, with **Sync automatically** on.
3. Install `rethread` from that marketplace. Nothing is uploaded, and no project needs a step of its own.

**Updating it** takes a merge to `main` and nothing else. A changed plugin reached the account about 4 seconds after its merge. A new Cowork session then has it; on the Mac, Claude Code syncs in the background as a session starts, so the first session after a change may still have the old one and the next has the new one. An open session updating was not tested.

**Installing it where Claude can't reach the marketplace** (#22). A managed build of the Claude desktop app may block the plugin marketplace and offer only Customize > Add > Upload plugin. For those, each version of each plugin, Rethread's and each add-on's, from the one current when the zips began (#22) on, has a release zip (above), `<name>-<version>.zip`, on the repository's Releases page on GitHub, in the GitHub Release `<name>-v<version>`; Rethread's newest is the one marked Latest. The zips stay behind the repository's access, so the owner signs in to GitHub on that machine to download one.

1. On the Releases page, download the plugin's newest zip: `rethread-<version>.zip` first, then the zip of each add-on wanted.
2. Upload it as `plugins/rethread/README.md` *Setting it up*, step 1, says. The zip holds the plugin under one folder named for it, which is what the upload takes, and nothing else.
3. Check it as *Telling whether what is installed is current* below says, and run the house rules' check (`plugins/rethread/README.md` *Setting it up*, step 5).

An uploaded plugin doesn't update itself, and nothing tells it a newer version exists. **Updating it** is uploading the newer zip the same way. Whether a personal upload of a newer zip under the same name replaces the installed version, as Anthropic's docs say it does for an organization's manual uploads, was not checked as of 2026-11-30: if Claude then shows two of it, or refuses the upload, remove the installed one and upload again.

The release workflow publishes the zips, in its `publish` job, after its `release` job: `bin/release --zips`, given the GitHub Releases that have their zip, writes each listed plugin's releases since the newest of those (its last release alone, where none has), each from the commit that set its version, and the job makes sure each version has its GitHub Release with the zip attached. It decides from `main`'s history, so a publish that failed is caught by the next run, even after a later release, and a zip once published is never replaced. Before writing any, it checks what they hold as a release is checked (*What ships holds nothing of its developer's* below), since the names grow when the owner adds a project: on a finding, or with no names, it publishes nothing and the run is red.

**Its own README**, `plugins/rethread/README.md` at the top of its folder, is for the owner, not for sessions (#25): an owner who has only a release zip opens it to learn what Rethread is, how to set it up and how to update it. It names no version, so a release leaves it alone. Its *Setting it up* is the one account of the owner's steps of setting up, told there and nowhere else: the shared rules' `plugins/rethread/rules/README.md` *Setting up*, the `setup` skill and the recipe, `plugins/rethread/rules/prompts/adding-a-project.md`, point to it (#66). `tests/plugin-readme.sh` checks it says each step, and that each workaround for how the app behaves is stated once.

**Changing it** means changing the master in a PR, the hooks and the shared rules included: the plugin carries a copy of those rules in `rules/` (`AGENTS.md` *Where the rules are read from*), so a change to one is a change to the plugin. Run `bin/brain rules` after it; `tests/plugin-rules.sh` fails while the copy differs from its masters. The PR leaves the version alone, and `tests/save-skill.sh` fails one that changes it from its merge-base with `main`.

**Its version is set after the merge, by the release workflow** (`.github/workflows/release.yml`, #136), so two plugin PRs open at once never take the same number. On every push to `main`, one run at a time, it runs `bin/release`: if the plugin changed since the last release, that raises the minor version, writes the same number in `version` in `plugins/rethread/.claude-plugin/plugin.json`, in each skill's `SKILL.md` and in `scripts/VERSION`, the stamp a rethread folder's copy of the scripts is checked by (`AGENTS.md` *Scripts*), and the workflow pushes that one commit, a **release**, straight to `main`, as the deploy key whose private key is the secret `RELEASE_DEPLOY_KEY` of the Actions environment `versioning`: the `main` ruleset refuses the built-in token and lets deploy keys bypass it (#155). That push starts the workflow again, and that run releases nothing. A repository that runs this workflow needs the same: a deploy key with write access, and deploy keys in the bypass list of any ruleset on `main`. Its private key goes in an Actions environment named `versioning` whose deployment branches are `main` only, as that environment's secret `RELEASE_DEPLOY_KEY`, and never as a repository secret, which any workflow run on any branch can read and push past the ruleset with. Create that environment, with its restriction, before the workflow first runs: a run that names an environment that doesn't exist creates it with no restriction. Without the environment's secret, a run with a release to push fails and says so. Its `publish` job (*Installing it where Claude can't reach the marketplace* above) runs outside that environment, with a token the workflow lets write tags and GitHub Releases for that job alone; a ruleset on tags would have to let it. It decides from `main`'s history, not from the push, so a run that failed is caught by the next; a release that failed shows as a red `release` run in the repository's Actions. A skill's stamp is its "This is version" line, which the release rewrites: any other version it cites is prose. Every change gets a new version because whether a change without one syncs was not tested. `tests/save-skill.sh` fails if the stamps differ, and `tests/release.sh` checks `bin/release`.

**What ships holds nothing of its developer's** (#161). Every owner installs the plugin's folder and the marketplace listing, so neither may name the owner, one of the rethread folder's projects other than Intake (by the name the plugin's hooks give Intake's folder, `INTAKE` in `hooks/brain.py`), or a path in a real user's home folder; who made the plugin or the listing is authorship, and allowed, though not a home folder in it. `bin/brain names` refuses to store names without the owner's. `bin/leaks.py` checks for them, and a finding names its file and line, never the name. It runs in `bin/test` (`tests/what-ships.sh`), so a PR sees the refusal before it merges, and `bin/release` refuses a release on a finding, or when it has no names to check by. In a worktree it takes the names from the rethread folder `bin/brain where` names; elsewhere, as in CI, from the Actions secret `BRAIN_NAMES`, which the `tests` and `release` workflows pass it. With neither, as in a fresh clone or a PR from a fork, the tests still check home folders and say they couldn't check names. `bin/brain names` reads the names from the rethread folder and stores them as that secret: run it once, and again after adding a project, since the secret is only as fresh as its last run. A repository that runs the release workflow needs the secret too. A name that is an ordinary word is left out, on that machine, with `git config --add brain.notNames <word>`.

**Telling whether what is installed is current:**

- In any session, iPhone included, ask "which version of rethread do you have?" and compare it with `plugin.json` on `main`.
- Installed by upload, compare that version with the plugin's newest GitHub Release on the Releases page. The house rules' refusal in the check at the end of setting up names it too.
- On the Mac, `bin/brain skills` compares the installed copies it finds with the master word for word. Run it in the main checkout, pulled up to date.

**Where it loads.** The plugin is account-wide, so it is there in sessions that have nothing to do with the rethread folder, and each skill says it stays out of them. A Claude Code session on the Mac is a session of the rethread folder once `curate` has made it the curator of a project the owner picks (#170); before that, and in a cloud Code session, it is not. To keep it out of a project altogether, commit `"enabledPlugins": {"rethread@synced": false}` in that project's `.claude/settings.json`.

**Its hooks** are the house rules, which refuse what a curator may not do to the rethread folder and say why (`plugins/rethread/hooks/README.md` says what they refuse, what they can't, and how to check them). They run in every session on the account, but act only on Cowork's tools for the Mac, in a Cowork session whose host is the Mac, and otherwise in Claude Code only in a session `curate` made a project's curator: never in the maintainer's, or in any other Code session. A second hook there, in a Cowork session whose host is the Mac only, turns a read of the cloud host's place for the shared rules, which only an earlier Instructions line names, into a message giving the owner the current line (#39).

**Not installed, or not synced yet:** a session in the rethread folder with reach reads the master and follows it (`AGENTS.md`, *Conversations*).

## Add-ons

An add-on is a plugin of its own at `plugins/<name>/`, beside `rethread` in the same marketplace (decided 2026-11-29, #5; under `plugins/` since 2026-12-13, #65). `make-video` is the first. Adding one is its folder and its line in `.claude-plugin/marketplace.json`, and nothing else: everything that acts on a plugin reads the listing (`bin/listing.py`).

- **What it holds:** its `.claude-plugin/plugin.json`, named as its line in the listing is, and its skills in `skills/<skill>/`. No hooks and no copy of the rules: it borrows Rethread's, which its session has already read (in Cowork where the `read-first` skill read them, in Claude Code where `curate` did), and Rethread's house rules guard the rethread folder in its sessions too. Where Rethread isn't installed, each of its skills says it needs Rethread and does nothing else.
- **What `rethread` says of it:** nothing. Rethread's folder, its copy of the shared rules included, names no add-on, and `tests/add-ons.sh` fails a change that names one there. A shared rule that needs to say something of add-ons says it of all of them, as `README.md` *Add-ons* does.
- **Installing it:** as `rethread` (*The plugin* above), from the same marketplace, by an owner who wants it.
- **Its version is its own.** `bin/release` releases each listed plugin that changed since that plugin's own last release, found in its own `plugin.json`'s history, and leaves the rest as they were; a release of several is one commit naming each. An add-on's first `plugin.json` is its first release, at 1.0.0, and `bin/release --check` fails a new one at any other. `scripts/VERSION` is Rethread's alone.
- **What ships is checked** for each listed plugin as for Rethread's (*The plugin* above, *What ships holds nothing of its developer's*), and `bin/brain skills` checks an add-on's skills against the copies installed in that add-on.
- **What doing its work teaches** is kept as any skill's: a next step for the `rethread` project that names the skill by its own name (`AGENTS.md` *Next steps*), so a skill that moves into an add-on keeps what was kept about it.

## Changing a skill

This is for a skill no plugin carries; *The plugin* above says how those change. Change the master, then install it again in Cowork. A change made anywhere else, such as in a Cowork session or in the app, is drift:

```sh
bin/brain skills
```

It compares every installed copy it can find with its master, and says per skill: `in sync`, `DRIFT` (which copy and which files differ), `not installed`, or `NO MASTER`. It only reports. To keep a change made elsewhere, run `bin/brain backup`, then copy it over the master; otherwise reinstall from the master.

It looks for installed copies in the desktop app's local skill cache and in `~/.claude/plugins/synced`, where Claude Code keeps the plugins it syncs. Both are other programs' own folders and may move. When it says `not installed` for a skill you know is installed, the folder has moved: point `BRAIN_SKILL_COPIES` at the new one. A copy Claude Code has marked stale, the one a plugin update replaced and nothing loads, is skipped, and the line says how many it skipped.

## What the work teaches

What doing the work taught about how a skill should work is kept at close as a next step for the `rethread` project (`AGENTS.md` *Next steps*), naming the skill by its own name. It stays in the owner's rethread folder: rethread's maintainer sees only the steps in a rethread folder of their own, and turns one they take up into an issue here that carries the problem, not the step (decided 2026-12-17, #79). No master has a section that reads anything before the skill runs to override it: a skill changes only at its master, and reaches sessions when that change does. `CLAUDE.md` says how the maintainer reads the open steps before changing a skill.

Before telling the owner a step is answered, check that sessions carry the change: for a skill in the plugin, *The plugin* above, *Telling whether what is installed is current*; for a `content` one, `bin/brain skills` says `in sync` once it is reinstalled; for one in `.claude/skills/`, the main checkout is pulled up to date.

## Removing a replaced skill

A replaced skill's copy stays in the owner's account until they remove it, and a session may run it in place of the new one. `simplrstudio-video` was replaced by `make-video` (`rranauro/second-brain#64`). The owner:

1. Start a new session in a project that makes videos, and check that it has `make-video` and can say which formats have been made.
2. Once you have seen the new skill work, and not before, remove the old one: in Claude, Customize > Skills > `simplrstudio-video` > "..." > Delete (Claude's help pages, read 2026-11-24). The old one was installed as a plugin of its own, and no page found says how a personal plugin is removed, so if it isn't under Skills, look under Plugins (not checked).
3. Start another new session and check that it no longer offers the old one. `bin/brain skills` can't tell: it looks only for the plugin's skills and those a project declares.

## Decisions

- **2026-12-17: what the work teaches about rethread stays in the owner's rethread folder, as a step for its `rethread` project** (#79). This repository's issues are where the maintainer keeps track of rethread (#78), but most owners can't reach it, and a step may hold what a ticket must not, so close still offers the step to every owner and it never leaves their folder. Close can't tell whether the owner is rethread's maintainer, so keeping the project only for the maintainer was set aside, and the rules no longer promise that the maintainer takes a step up: the maintainer reads the steps in their own rethread folder beside this repository's issues before changing a skill (`CLAUDE.md`), and turns one they take up into an issue that carries the problem, not the step. Stopping the offer was set aside too: it would leave every owner nowhere to keep what the work taught them about rethread.
- **2026-12-17: rethread doesn't call itself or the rethread folder a "second brain"** (#76). A model reads the phrase as capture-everything personal knowledge management, which rethread's keep-only-on-yes, tagged claims are not, and its value as a trigger was circular: an owner said it because the plugin taught it. This reverses #6's "positioning only" exception and #10's "second brain" trigger. An owner may still call their folder that in their own instructions; the legacy `second-brain` folder names and `BRAIN.md` stay valid.
- **2026-12-13: every plugin the marketplace lists is under `plugins/`** (#65). The marketplace lists `rethread` and each add-on as peers, so a top-level `add-ons/` beside `plugins/` drew a line the marketplace doesn't. `make-video` moved to `plugins/make-video/`, keeping its name, so an install from the marketplace keeps getting its updates, and its version, which `bin/release --check` reads at the merge-base where the listing put it then. An add-on is still what `README.md` *Add-ons* says it is, which no folder needs to show.
- **2026-12-13: a skill's home is the plugin, an add-on or a project's `content`, and `skills/` is gone** (#64). No project used the `repo` home, so `skills/` held only its README. How the plugin is built, installed, updated and released, which only a developer reads, moved to this file. A declaration that still gives `repo` fails `tests/projects.sh`, which says what to give instead.
- **2026-12-12: one skill, `converse`, leads every conversation** (#55). Nine skills, each with its own trigger, made it impossible for the owner to predict which would fire, or when they would be asked to approve something. One skill reads what the owner brings, looks things up and uses the wiki as background, and close is the one ask. It takes over from `discuss`, `examine` and `save`.
- **2026-12-12: what the work teaches about a skill is a next step for the `rethread` project** (#53). Lessons, kept in `lessons/<skill>/` and read before each run to win over the skill until folded, are retired with their script and their folds. A skill no longer corrects itself between releases: what a session learns reaches it when the maintainer makes the change and it is released.
- **2026-11-29: `make-video` becomes an add-on, in this repository** (#5). Rethread's plugin holds its processes, and `make-video` is a task skill a project may use, so it is a plugin of its own an owner installs only if they want it, kept at `add-ons/make-video/` (moved to `plugins/make-video/` 2026-12-13, #65) and listed in the same marketplace. This replaces the decision of the same day, on `rranauro/second-brain#146`, to move it to a repository of its own: one repository has one release pipeline and no window in which an install has the skill from two plugins. It borrows Rethread's rules rather than carrying a copy, which would drift whenever one plugin updates before the other, or finding Rethread's files in another program's folders. Each plugin has a version of its own, since one shared version would change the add-on's with every change to Rethread.
- **2026-11-25: no project declares a skill the plugin carries** (#83). Each project listed four of them, so adding one that every project uses meant editing every project, which can't be done to a project a client made. The plugin's folder already says what it carries and where each is maintained. `make-video` was declared only by the project that makes videos; that project's purpose still names it.
- **2026-11-24: one `make-video` skill, in the plugin, replaces `simplrstudio-video`** (`rranauro/second-brain#64`). Its method was written for one project and one kind of video, and video lessons lived in three places that disagreed. One skill covers every format, since nearly every lesson holds for any of them, and says which have been made. It is a single file: no one has checked that a skill's extra files reach an iPhone session. Worth another look when a second format has been made.
- **2026-11-24: a general skill's master is in the `rethread` plugin, and `save` is the first** (#61; `discuss` and `close` came with #62, `examine` with #65). An upload drifted, and a prompt depended on the project and on reach. #58 found that a plugin from this private repo updates itself on each merge, so the plugin's folder is the master. This takes the place of #8's rule that every tracked master is in `skills/`, which nothing uses since `rranauro/second-brain#64`.
- **2026-11-23: `simplrstudio-video` is maintained here, as `repo`.** It was made in a SimplrStudio marketing session and synced to the account, so no one could say where it was maintained, and nothing showed its history (#8). Its text is a method with no private details. What changes per video already goes to that project's `content/lessons-learned.md`, which is gitignored. So it is tracked, and that gives it a history. Its master was copied verbatim from the installed copy. (Replaced 2026-11-24 by `make-video`, above, and the `repo` home retired 2026-12-13, above.)
