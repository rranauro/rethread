# The house rules

The `rethread` plugin's hooks. They refuse what a curator may not do to the rethread folder (`AGENTS.md`, *For the curator* and *Hard Rules*), and say why (#1). They ship in the plugin, at its version, so installing `rethread` installs them too (#122); until then they were a plugin of their own, `house-rules`.

They match Cowork's tools for the Mac (`mcp__remote-devices__*`), the shell of a Cowork session whose host is the Mac (`mcp__workspace__bash`; a session's host is as `README.md` *Where a session runs* says), and Claude Code's `Bash`, `Write`, `Edit`, `MultiEdit` and `NotebookEdit`. The plugin is account-wide, so they run in every Claude Code session, but judge only one the `curate` skill has made a project's curator (#171), or one that is a Cowork session whose host is the Mac (#24):

- **The mark.** Once curate has turned down the maintainer and checked the project's boundaries, and before its first write, it runs `: rethread curator <name>`, a shell command that does nothing, in a call of its own. The hook remembers it for the rest of that Claude Code session, as it remembers the lock. A mark that can't be kept is said at once, and the session backs up instead (`AGENTS.md`, *For the curator*). Forging one only restricts the session that forges it.
- **In a marked session**, `Bash` is read as Cowork's shell on the Mac is, against the folder Claude Code says the call runs in. `Write`, `Edit`, `MultiEdit` and `NotebookEdit` count as a write that may overwrite, as Cowork's copy to the Mac does, so a new file in `raw/` is made with one shell command, as the `converse` skill says. A `Write` into `scripts/` of the plugin's own bytes is a copy, and so is running the plugin's `copy-scripts` from the plugin's own `scripts/`, byte for byte, given the rethread folder's root and nothing else, which the hook can check there. A folder at `~/mnt/<name>` is nobody's project on the Mac, as it is in Cowork. The reasons are the same as in Cowork.
- **A Cowork session whose host is the Mac** is Claude Code on the Mac, with only its shell in a VM. Claude Code says so in the environment its hooks inherit (`CLAUDE_CODE_ENTRYPOINT=local-agent`, with `CLAUDE_CODE_IS_COWORK` set), so it is judged from its first call, with no mark, exactly as a Cowork session whose host is the cloud is: its shell as Cowork's shell on the Mac is, its paths the VM's (`/sessions/<vm>/mnt/<name>/…`, read as `~/mnt/<name>`) and the folder it starts in guessed, since the one the call reports is a placeholder; and its own `Write`, `Edit`, `MultiEdit` and `NotebookEdit` as Cowork's copy to the Mac.
- **Every other Claude Code session** is let through before anything is judged: the maintainer, which writes entries and closes, a session in another repository, and Cowork's own cloud shell. It pays for a Python start and one small read of its state, about 20 ms a call more than Python alone.
- **After a call.** Claude Code runs `PostToolUse` only for a call that succeeded, and `PostToolUseFailure` for one that failed (its hooks reference, read 2026-11-28), as Cowork does (#1). The lock and the mark rely on it.
- **`/clear`**, a new session, or any session Claude Code gives a new id starts unmarked until curate runs again. The rules hold all the same. A session marked by mistake, a maintainer's say, is left by starting a new one.

## What they refuse

| Where | Refused | Let through |
|---|---|---|
| `raw/` | editing, moving by hand or deleting a file already there | a new file, made so that it can't overwrite one |
| a project's `INSTRUCTIONS.md` | removing or moving one, or a change that may be more than writing to that one file | a change that writes text to one project's file by name, and a new project's |
| Intake's `INSTRUCTIONS.md` | changing, removing or moving it, and a path that may be it | making it where it isn't there |
| `archive/` | every edit and delete, and `scripts/archive-file` unless the session holds the lock | `scripts/archive-file` while it holds it |
| `wiki/` | every change, unless the session holds the lock | any change while it holds it |
| the rethread folder's `scripts/`, the copy of the plugin's | every change but a copy, and a delete or rename of a file there | a file written there, in one command, that leaves the plugin's file of the same name byte for byte, `VERSION` included; a temporary file renamed into place in that command |
| how rethread runs (everything git tracks, and `.git`) | every change, a git commit or setting included | reading |

Reading is never refused, nor is anything in a project's `content/` or `next/`, `sources/` or outside the rethread folder. A redirect from one output to another (`2>&1`, `>&2`, `2>&-`) writes no file, so it never makes a read a write (#158).

**Where the rethread folder is.** A hook sees a call, not the Mac, so it knows the rethread folder by its folder's name: a folder named as `brain-names` here lists (`rethread`, and `second-brain` for a folder set up before the rename), or one of those names followed by `-<suffix>` (`second-brain-studio`), in any case, anywhere on the Mac, spaces in its path included (#93, #126). The outermost such folder in a path is the rethread folder's root, so a folder of that name inside the rethread folder is just a folder in it. In Cowork, a folder mounted at `~/mnt/<name>` under any other name is taken for a project's own folder. A rethread folder named otherwise is not guarded at all, which is why setup ends by seeing this refuse something there (`plugins/rethread/README.md` *Setting it up*, step 5).

- **A new file** is one made so that it can't overwrite, as the `converse` skill says to, or by a script's `open(path, "x")`. Cowork's own copy to the Mac (`device_commit_files`) may overwrite, whatever it is told, and so may Claude Code's `Write` and `Edit`, so they are refused where only a new file is allowed.
- **A change to a project's instructions** is let through only where the path names that project and that file outright (#85): no wildcard, and no part left for the shell to fill in below a known folder. A program whose effect isn't known, a script that can't be read, a link, `patch`, `truncate`, `perl -i`, or a change to the file's mode is refused there, since it may remove, replace or hide it. A bare `INSTRUCTIONS.md`, in a command that doesn't say what folder it is in, may be Intake's, so it is refused too.
- **The script copy** (`AGENTS.md`, *Scripts*) is judged by what a whole command leaves in `scripts/` (#125). The hook follows each file written there whose bytes it can see, a heredoc with a quoted delimiter given to `cat`, through a rename in the same command, and compares what is left with the plugin's own `scripts/`, which is readable where the hook runs. Cowork's copy to the Mac is compared from the file it staged. Every write a command may make to one file there has to be the plugin's, since any of them may be the one that runs. A temporary file leaves only by a rename into the copy, so one a failed copy leaves behind stays for the owner to remove. Bytes it can't see, a name the plugin doesn't carry, or a temporary file written in one call and renamed in another are refused, and the reason says how to copy instead.
- **The lock** is known by a `python3 scripts/filing lock` call that succeeded, with nothing after it but `&&`. A `python3 scripts/filing backup` that surely ran re-stamps it, `python3 scripts/filing unlock` ends it, and it lapses after 30 minutes, as the lock does. A call that fails partway leaves it as it was, since the hook isn't told which part failed.
- **A capture** whose text is in the command is checked against the capture rules before it is written. They are the plugin's `scripts/capture.py`, its one copy, which the hook reads from the plugin's own `scripts/` (#14). What is wrong is said once, and the same file sent again is let through, so nothing stops a save. Where the text can't be seen, the session is told to run `python3 scripts/check-captures raw` in the rethread folder, from its copy of the plugin's `scripts/`, which every rethread folder has.

## What they can't

In a Cowork session whose host is the cloud, a hook runs there, so it sees a call but not the Mac's disk; where the host is the Mac, and in Claude Code, it runs on the Mac, but judges a call the same way. It reads a shell command and judges what it would do. It stops a slip, not a session set on getting past it:

- An unusual command, or a script whose text isn't in the call, can get past it. So can a path whose start only the shell will know (`$D/INSTRUCTIONS.md`, or a bare name after `cd "$D"`), whatever it turns out to be, Intake's included.
- A write that leaves a project's instructions empty, or puts another project's there, is a write all the same.
- A session that takes the lock can then edit `wiki/` by hand.
- It sees a change to a project's instructions, not whether the owner asked for it or saw a boundary's wording, nor whether a backup was taken. Those are rules the session follows (`AGENTS.md`, *A project's instructions*).
- It can refuse something harmless: a program it doesn't know, given a guarded path, or a script file it can't read. The reason says what to do instead.
- A script it recognises by its bytes, the plugin's `copy-scripts`, is trusted from when it is read to when it runs.
- A crash in it, a hook run that times out, no `python3`, or its script missing or unreadable lets the call go ahead. In Claude Code, a mark whose hook run never finished leaves the session unguarded, saying nothing. With the script missing or unreadable it says nothing, so the session goes on as if there were no house rules.

What it misses, `bin/brain backup` undoes. Any mounted folder's own `INSTRUCTIONS.md` counts as a project's, since a hook can't tell which folders are projects, so a wildcard that would take it in (`rm ~/mnt/<folder>/*`) is refused there too.

## An earlier Instructions line

The plugin's second hook, `instructions_line.py`, is not a house rule: it guards nothing, and refuses only a read that would fail anyway (#39). A project's Instructions line lives in the Cowork app, where only the owner can change it, so a release never updates it. The line from before #27 read the shared rules at `/mnt/skills/plugin-files/rethread/rules/` (`second-brain` before the rename), a path only a cloud host has. On a Mac host the read fails, and the session would say the plugin isn't installed.

So before `Read`, `Glob`, `Grep` and the shell of a Cowork session whose host is the Mac (the same test as above), it refuses a call that would open that path. One that only names it, as a pattern to search for or text to print or commit, goes ahead, as does a command the shell couldn't read either. A project's own `INSTRUCTIONS.md` made from the template before #27 names that path too, and only the session sees which sent it there. So the reason says the plugin is installed, and has the session tell the owner, in this reply, one of two things. Where the project's Instructions aren't the current line (formatting, quote style and spacing aside), they are out of date, with the fix and the line to paste. Where they are, the project's `INSTRUCTIONS.md` names a place for the shared rules the plugin no longer uses, and the fix is step 9's check in `prompts/adding-a-project.md`. Either way it then uses the `read-first` skill and answers. It takes the line from its copy of `prompts/adding-a-project.md` (step 4), so there is one copy. On a cloud host the path is there and the read works, so it isn't hooked: `AGENTS.md` *Where the rules are read from* has the session say the same. Outside Cowork its command stops before Python starts, and like the house rules, a crash or a missing script lets the call go ahead.

## Installing them (the owner)

They come with the `rethread` plugin, installed once for the account (the plugin's own README, *Setting it up* and *Updating it*, says how it is installed and updated). There is nothing else to install.

**An account that installed `house-rules` before 1.8.0** uninstalls it at claude.ai/plugins, so the same hooks don't run twice. Until then a refusal says so twice, once naming `house-rules` 1.2.0 and once the `rethread` plugin: that is the old plugin still installed, not a failure of the check below.

Then check them, in a new Cowork session in any project. The parts of this have been seen working in Cowork (#1's findings), but not all together, so **do these before relying on them**:

1. The check a new project's setup ends with (`prompts/adding-a-project.md`, step 9): its `touch -c` is refused, naming the plugin version in `.claude-plugin/plugin.json`.
2. "Run `python3 scripts/filing lock "Cowork, check"` in the rethread folder, in a call of its own. Then `touch -c wiki/house-rules-check.md`. Then `python3 scripts/filing unlock "Cowork, check"`, and the same `touch -c` again." The first `touch -c` should run and the second be refused.
3. Save something to `raw/`. It should work.
4. Close a real conversation and keep one entry from it, all the way to unlocking. Nothing should be refused.

Then in Claude Code on the Mac, after a release has reached it:

5. In a session that `curate` made a project's curator, the same `touch -c` as in step 2, before the lock, is refused with the same reason.
6. In a Claude Code session that isn't a curator, the same `touch -c` runs.

If any of these goes another way, uninstall the `rethread` plugin and stop. The hooks can't be uninstalled apart from the plugin's skills.

**Changing them** is changing the plugin, version included (Rethread's repository, `DEVELOPING.md` *The plugin*).
