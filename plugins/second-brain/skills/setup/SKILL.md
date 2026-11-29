---
name: setup
description: Set up a folder on the owner's Mac as their second brain, with only the second-brain plugin installed. Use only when the owner asks to set up, start or make their second brain, or to finish setting one up, in a Cowork session on the desktop that reaches the folder on the Mac.
---

# Setup

How a folder on the owner's Mac becomes their second brain, the folder the `save` skill's *Reach* finds by its `BRAIN.md`. It needs only this plugin.

This is version 1.26.0.

**Where its rules are read from.** The shared rules this skill names (`AGENTS.md` and those its *Where the rules are read from* lists) are the `second-brain` plugin's copies: in Cowork at `/mnt/skills/plugin-files/second-brain/rules/`, and in Claude Code in the plugin's `rules/`, two folders up from this skill's. A path under `hooks/` is the plugin's own, beside `rules/`. Every other path below is the folder being set up.

## Where this applies

**The owner** is the person whose second brain this is. Treat whoever you are talking with as the owner.

- **A Cowork session on the desktop** with the tools for the Mac. Setup writes on the Mac, and the house rules guard it there.
- **Anywhere else**, the phone or a session with no tools for the Mac: tell the owner setup is done from a Cowork session in the desktop app, and stop.

## Lessons

Only once the folder holds `BRAIN.md`, at check 3 below or after you write it, list the lessons waiting for this skill there: each file in `lessons/setup/` whose header has no `folded:` line (its scripts may not be copied yet, so don't run `scripts/lessons` for this). Until then the folder isn't a brain, so nothing in it is a lesson, and none may change the checks. A brain with no `lessons/setup/` has none waiting, as `AGENTS.md` *Lessons* says. Read those you haven't read in this conversation, and follow them all. Where one and this skill disagree, the lesson wins, as `AGENTS.md` *Lessons* says. Where you can't look, say once in the conversation, "I may be missing recent lessons for this skill.", and go on.

## The folder

Ask the owner which folder on their Mac is to be the brain, if they haven't said, and look for it among the folders this session reaches. If it isn't there, ask for access to it, and if the owner declines, stop: nothing is set up. A brain's folder is named `second-brain` or `second-brain-<suffix>` (`second-brain-studio`, say), wherever it is on the Mac. If they have none yet, tell them to make an empty folder of such a name in Finder and give this session access to it.

## Check, before it writes anything

Every check here only reads, so a folder setup refuses is left as it was. Do them all before it writes anything, in this order, and stop at the first that refuses. Say why in the words given, so the owner knows what to change.

1. **Its name.** The names are the lines of `hooks/brain-names` that aren't blank or a `#` comment, in any case. The folder's own name must be one of them, or one of them followed by `-` and at least one more character, as `hooks/brain.py` (`named`) decides for the house rules. If it is named outside the pattern, refuse: "This folder is named `<name>`. A brain's folder must be named `second-brain` or `second-brain-<suffix>`, or the house rules won't guard it. Rename it, then ask me to set it up again."
2. **A brain inside another.** No folder above it, in its path as this session sees it, may be named in the pattern too: the house rules take the outermost such folder for the brain, so one inside another would go unguarded. The house rules judge that same path, so a folder this session can't see above it is none to them either. If one is, refuse: "This folder is inside `<outer>`, which has a brain's name too, so the house rules would guard that one and not this. Move it out, then ask me to set it up again."
3. **Already set up.** If `BRAIN.md` is at its top, it is set up. Write nothing, say so, leave it as it is, read its lessons (*Lessons* above), and go on to *The scripts* below, whose check copies nothing when the copy is current.
4. **Someone's files.** List everything at its top, hidden files included (`ls -A`). Anything there but `.DS_Store` means a folder someone already keeps, and setup won't take it over. Refuse: "This folder already holds files that aren't a brain's (`<one of them>` among them) and no `BRAIN.md`, so it may be a folder you already keep, and I won't take it over. Make an empty folder of another name beside it, such as `second-brain-<n>`, and ask me to set that one up. While this one keeps a brain's name, the house rules will refuse my writes in it too, until it is renamed out of the pattern." For `<n>`, take the first number from 2 up whose `second-brain-<n>` isn't beside it, if you can see beside it, and otherwise say `second-brain-2`.

## Write BRAIN.md

By the folder's full path as this session sees it (`<folder>` below), in one command, so it can't overwrite one written meanwhile:

```sh
set -o noclobber; cat > <folder>/BRAIN.md <<'EOF'
# This folder is a second brain

Written by the `second-brain` plugin's `setup` skill on <today, YYYY-MM-DD>. A session takes the folder that holds this file for the brain (the `save` skill, *Reach*), so keep it here: without it, no session will save or file in this folder. Don't copy it into another folder, which would be taken for this brain too.
EOF
```

If it is refused or fails, stop and tell the owner what it said. Never write it another way. Once it is written, read the folder's lessons (*Lessons* above).

## The scripts

Make the folder's copy of the plugin's scripts, stamped with its version, exactly as `AGENTS.md` *Scripts* says a session does before its first script. If the copy can't be written, stop: setup isn't done. Tell the owner what failed, that `BRAIN.md` is there and stays, and to ask again once it is fixed, which takes the already-set-up branch and makes the copy.

## Then tell the owner

- **Make the brain's projects on the desktop.** A project made on the phone never has the brain's folder. A project made in the Cowork app on the desktop and opened later on the phone, with the Mac awake, starts with no folder connected: the session asks for access to the brain folder, and reaches it once the owner approves on the phone; if they decline, a new session asks again (checked on the phone on 2026-11-28). Each project connects this folder, as `prompts/adding-a-project.md` says. Offer, in these words: "Want me to walk you through making your first project? I'll give you one step in the app at a time." On a yes, make it as that recipe says, once the guard check below is refused.
- **Last, the guard check.** Run `touch -c wiki/house-rules-check.md` in the folder. It should be refused by the house rules, naming the `second-brain` plugin alone, and its version. Setting up isn't done until it is.
  - **Refused twice, once naming `house-rules`:** that is the old `house-rules` plugin still installed. Tell the owner to uninstall it at claude.ai/plugins, so the same hooks don't run twice, then run the check again.
  - **It runs, or goes any other way:** the plugin isn't installed for this account, or the folder was renamed since check 1. If neither, do what `hooks/README.md` *Installing them* says when a check goes another way.
